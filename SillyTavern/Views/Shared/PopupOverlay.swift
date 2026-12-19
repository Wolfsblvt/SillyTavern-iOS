import SwiftUI
import UIKit

/// Shows SillyTavern's popups above everything else in the app, open sheets included.
///
/// A popup can open on any screen: SillyTavern asks while a chat loads, a command asks a minute later. It blocks
/// SillyTavern until it is answered, so it must never wait somewhere the user can't see it.
struct PopupHost: UIViewRepresentable {
    let runtime: STRuntime
    let palette: Palette
    let popup: STPopup?

    func makeCoordinator() -> PopupPresenter { PopupPresenter(runtime: runtime) }

    func makeUIView(context: Context) -> UIView {
        let anchor = UIView()
        anchor.isUserInteractionEnabled = false
        context.coordinator.anchor = anchor
        return anchor
    }

    func updateUIView(_ anchor: UIView, context: Context) {
        context.coordinator.update(popup: popup, palette: palette)
    }

    static func dismantleUIView(_ anchor: UIView, coordinator: PopupPresenter) {
        MainActor.assumeIsolated { coordinator.close() }
    }
}

/// What the popup window shows now.
@MainActor
@Observable
final class PopupScreen {
    var popup: STPopup?
    /// The page's own popup is shown here, because no screen of the app shows the page right now.
    var showsPage = false
    var palette = Palette(look: .sillyTavern, theme: .fallback, mode: .system, systemScheme: .dark)

    var isEmpty: Bool { popup?.native == nil && !showsPage }
}

@MainActor
final class PopupPresenter {
    weak var anchor: UIView?
    private let runtime: STRuntime
    private let screen = PopupScreen()
    private var window: UIWindow?
    private weak var previousKeyWindow: UIWindow?
    private var check: Task<Void, Never>?
    private var hiding: Task<Void, Never>?

    init(runtime: STRuntime) {
        self.runtime = runtime
        runtime.placement.didPlace = { [weak self] in self?.checkPage() }
    }

    func update(popup: STPopup?, palette: Palette) {
        screen.palette = palette
        window?.overrideUserInterfaceStyle = palette.dark ? .dark : .light
        guard popup != screen.popup else { return }
        screen.popup = popup
        if popup == nil || popup?.native != nil { screen.showsPage = false }
        refresh()
        checkPage()
    }

    func close() {
        check?.cancel()
        hiding?.cancel()
        runtime.placement.didPlace = nil
        screen.popup = nil
        screen.showsPage = false
        hideWindow()
    }

    /// The page's own popup is fine where the page is on screen. Otherwise it comes to the user.
    private func checkPage() {
        check?.cancel()
        guard let popup = screen.popup, popup.native == nil, !screen.showsPage else { return }
        check = Task {
            // A chat that is opening, or a sheet that is closing, takes a moment.
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled, screen.popup == popup, !isPageInView else { return }
            screen.showsPage = true
            refresh()
        }
    }

    private var isPageInView: Bool {
        runtime.placement.isOnScreen && anchor?.window?.rootViewController?.presentedViewController == nil
    }

    private func refresh() {
        hiding?.cancel()
        if !screen.isEmpty { showWindow(); return }
        guard window != nil else { return }
        hiding = Task {
            // Until the popup has faded out.
            try? await Task.sleep(for: .milliseconds(250))
            if !Task.isCancelled, screen.isEmpty { hideWindow() }
        }
    }

    private func showWindow() {
        guard window == nil, let scene = anchor?.window?.windowScene else { return }
        let controller = UIHostingController(rootView: PopupOverlay(screen: screen, runtime: runtime))
        controller.view.backgroundColor = .clear
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .normal + 1
        window.backgroundColor = .clear
        window.overrideUserInterfaceStyle = screen.palette.dark ? .dark : .light
        window.rootViewController = controller
        previousKeyWindow = scene.keyWindow
        window.makeKeyAndVisible()
        self.window = window
    }

    private func hideWindow() {
        guard let window else { return }
        window.isHidden = true
        window.rootViewController = nil
        self.window = nil
        previousKeyWindow?.makeKey()
    }
}

/// The content of the popup window: the app's card, or the page's popup with a way out.
private struct PopupOverlay: View {
    let screen: PopupScreen
    let runtime: STRuntime
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The window opens empty, so that the first popup arrives like the next ones.
    @State private var isOpen = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if isOpen, !screen.isEmpty {
                    Color.black.opacity(0.5)
                        .ignoresSafeArea()
                        .transition(.opacity)
                        .accessibilityHidden(true)
                }
                if isOpen, let popup = screen.popup, let content = popup.native {
                    PopupCard(popup: popup, content: content, maxHeight: geometry.size.height - 32)
                        .id(popup.id)
                        .frame(maxWidth: content.wide == true ? 640 : 420)
                        .padding(16)
                        .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.scale(scale: 0.95).combined(with: .opacity))
                } else if isOpen, screen.showsPage, let popup = screen.popup {
                    PagePopup(popup: popup, safeArea: geometry.safeAreaInsets)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .animation(.snappy(duration: 0.2), value: screen.popup?.id)
        .animation(.snappy(duration: 0.2), value: screen.isEmpty)
        .animation(.snappy(duration: 0.2), value: isOpen)
        .onAppear { isOpen = true }
        .environment(runtime)
        .paletteStyled(screen.palette)
    }
}

/// A popup the app draws itself: SillyTavern's panel, its text, its inputs and its buttons.
private struct PopupCard: View {
    let popup: STPopup
    let content: STPopup.Content
    let maxHeight: CGFloat
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette
    @State private var values: [String: String] = [:]
    @State private var textHeight: CGFloat = 0
    @State private var buttonsHeight: CGFloat = 0
    @State private var answering = false
    @FocusState private var focusedField: String?

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: content.leading ? .leading : .center, spacing: 12) {
                    ForEach(Array(content.blocks.enumerated()), id: \.offset) { _, block in
                        BlockText(block: block, leading: content.leading)
                    }
                    if !content.fields.isEmpty {
                        VStack(spacing: 12) {
                            ForEach(content.fields) { field($0) }
                        }
                        .padding(.top, content.blocks.isEmpty ? 0 : 4)
                    }
                    if let notice = content.notice {
                        Label(notice, systemImage: "exclamationmark.triangle.fill")
                            .font(palette.font(.meta).weight(.semibold))
                            .foregroundStyle(palette.danger)
                            .accessibilityIdentifier("popup-notice")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 4)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { textHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(textHeight, max(80, maxHeight - buttonsHeight)))
            buttons
                .padding(16)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { buttonsHeight = $0 }
        }
        .panel(radius: 16)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("popup")
        .onChange(of: content.fields, initial: true) { _, fields in
            for field in fields where field.fromPage || values[field.key] == nil { values[field.key] = field.value }
        }
        .onAppear { focusedField = content.fields.first { $0.focused && $0.type != .checkbox }?.key }
    }

    // MARK: Inputs

    /// Typing goes to SillyTavern as it happens, because some popups react to their inputs.
    private func value(of field: STPopup.Field) -> Binding<String> {
        Binding(
            get: { values[field.key] ?? field.value },
            set: { value in
                guard values[field.key] != value else { return }
                values[field.key] = value
                Task { await runtime.setPopupField(popup.id, key: field.key, value: value) }
            }
        )
    }

    @ViewBuilder private func field(_ field: STPopup.Field) -> some View {
        let text = value(of: field)
        Group {
            if field.type == .checkbox {
                Toggle(isOn: Binding(get: { text.wrappedValue == "true" }, set: { text.wrappedValue = $0 ? "true" : "false" })) {
                    RowText(title: field.label ?? "", subtitle: field.hint)
                }
                .toggleStyle(PaletteToggleStyle())
                .frame(minHeight: 44)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    if let label = field.label {
                        Text(label).font(palette.font(.meta).weight(.semibold)).foregroundStyle(palette.secondary)
                    }
                    TextField(field.hint ?? "", text: text, axis: field.type == .multiline ? .vertical : .horizontal)
                        .lineLimit(field.type == .multiline ? min(max(field.rows, 2), 6)...10 : 1...1)
                        .font(palette.font(.body))
                        .keyboardType(field.type == .number ? .numbersAndPunctuation : .default)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: palette.fieldRadius, style: .continuous).fill(palette.fill))
                        .focused($focusedField, equals: field.key)
                        // Return answers, as in SillyTavern. In a field of several lines it starts a new one.
                        .onSubmit { if let button = content.buttons.first(where: \.isDefault) { answer(button) } }
                        .accessibilityLabel(field.label ?? field.hint ?? "Answer")
                        .accessibilityIdentifier("popup-field")
                }
            }
        }
        .disabled(field.disabled || answering)
    }

    // MARK: Buttons

    /// Two short answers stand side by side, as in an iOS alert; everything else is stacked.
    @ViewBuilder private var buttons: some View {
        let stacked = content.stackedButtons
        if stacked.count == 2 {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    button(stacked[1])
                    button(stacked[0])
                }
                VStack(spacing: 8) { ForEach(stacked) { button($0) } }
            }
        } else {
            VStack(spacing: 8) { ForEach(stacked) { button($0) } }
        }
    }

    @ViewBuilder private func button(_ button: STPopup.Button) -> some View {
        let view = Button {
            answer(button)
        } label: {
            Text(button.label).lineLimit(2)
        }
        .buttonStyle(PopupButtonStyle(isDefault: button.isDefault, isDestructive: button.isDestructive))
        .disabled(answering)
        .accessibilityIdentifier("popup-button")
        if button.isCancel {
            view.keyboardShortcut(.cancelAction)
        } else if button.isDefault {
            view.keyboardShortcut(.defaultAction)
        } else {
            view
        }
    }

    private func answer(_ button: STPopup.Button) {
        answering = true
        Task {
            // Inputs that went away while the popup was open aren't part of the answer.
            let shown = Set(content.fields.map(\.key))
            await runtime.answerPopup(popup.id, button: button.key, values: values.filter { shown.contains($0.key) })
            // Still here: the popup refused, or the button does something else than closing it.
            answering = false
        }
    }
}

private struct BlockText: View {
    let block: STPopup.Block
    let leading: Bool
    @Environment(\.palette) private var palette

    var body: some View {
        switch block.style {
        case .title:
            Text(block.attributed)
                .font(palette.font(.section))
                .multilineTextAlignment(leading ? .leading : .center)
                .accessibilityAddTraits(.isHeader)
        case .text:
            Text(block.attributed)
                .font(palette.font(.body))
                .multilineTextAlignment(leading ? .leading : .center)
        case .bullet:
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("•").accessibilityHidden(true)
                Text(block.attributed)
            }
            .font(palette.font(.body))
            .frame(maxWidth: .infinity, alignment: .leading)
        case .code:
            Text(block.attributed)
                .font(.system(.footnote, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: palette.fieldRadius, style: .continuous).fill(palette.fill))
        }
    }
}

/// The default answer carries the accent, every other one the quiet fill.
private struct PopupButtonStyle: ButtonStyle {
    let isDefault: Bool
    let isDestructive: Bool
    @Environment(\.palette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    private var foreground: Color {
        if isDestructive { return isDefault ? .white : palette.danger }
        guard isDefault else { return palette.text }
        return palette.isSillyTavern ? .black.opacity(0.85) : .white
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(palette.font(isDefault ? .section : .body))
            .foregroundStyle(foreground)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background {
                RoundedRectangle(cornerRadius: palette.buttonRadius, style: .continuous)
                    .fill(isDefault ? (isDestructive ? palette.danger : palette.accent) : palette.fill)
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.5)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// The page's own popup over a screen that doesn't show the page. Everything else in the page is see-through.
private struct PagePopup: View {
    let popup: STPopup
    let safeArea: EdgeInsets
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette
    @State private var isReady = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if isReady {
                RetainedWebView(placement: runtime.placement).ignoresSafeArea(edges: .vertical)
            }
            Button {
                Task { await runtime.cancelPopup(popup.id) }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .panel(radius: 22)
            }
            .keyboardShortcut(.cancelAction)
            .padding(.trailing, 12)
            .padding(.top, 4)
            .accessibilityLabel("Close")
            .accessibilityIdentifier("popup-close")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        .task {
            // First hide the chat, then show the page: the chat must not flash up here.
            await runtime.setPopupStage(true, top: safeArea.top + 52, bottom: safeArea.bottom)
            isReady = true
        }
        .onDisappear { Task { await runtime.setPopupStage(false) } }
    }
}
