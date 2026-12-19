import SwiftUI

/// The sheets a conversation opens.
enum ConversationSheet: String, Identifiable {
    case chats, ai, tray, tools, speaker
    var id: String { rawValue }
}

/// One conversation: SillyTavern's own transcript in the retained page, with native chrome over it.
///
/// The header, stage and bottom band are SwiftUI and float over the page. Their sizes go to the page
/// as insets, so SillyTavern keeps the transcript's text clear of them and scrolls under them.
struct ConversationView: View {
    let subject: STSubject
    @Environment(STRuntime.self) private var runtime
    @Environment(Navigator.self) private var navigator
    @Environment(AppSettings.self) private var settings
    @Environment(\.palette) private var palette
    @State private var sheet: ConversationSheet?
    @State private var asksPersona = false
    @State private var stageOpen: Bool?
    @State private var composerFocused = false
    @State private var pageFrame: CGRect = .zero
    @State private var headerBottom: CGFloat = 0
    @State private var dockTop: CGFloat = 0

    private var thread: STThread? { runtime.openThread(of: subject) }
    private var isOpen: Bool { thread != nil }

    /// "Always" keeps the stage up, folding it while the user types; "On demand" opens it from the avatar.
    private var showStage: Bool {
        if let stageOpen { return stageOpen && !(composerFocused && settings.stage == .always) }
        return settings.stage == .always && !composerFocused
    }

    /// Extensions change their lines when SillyTavern opens a chat, so they wait for it.
    private var showsStatusLines: Bool { isOpen && !runtime.statusLines.isEmpty }

    var body: some View {
        HStack(spacing: 0) {
            if navigator.wide && showStage {
                StageView(subject: subject, layout: .column)
                    .frame(width: 300)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
            transcript
        }
        .animation(.snappy(duration: 0.28), value: showStage)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .sheet(item: $sheet) { which in
            ConversationSheetView(which: which, subject: subject, sheet: $sheet)
                .environment(runtime)
                .environment(navigator)
                .environment(settings)
                .paletteStyled(palette)
        }
        .task(id: personaQuestion) {
            guard personaQuestion != nil else {
                asksPersona = false
                return
            }
            // The sheet that opened this chat has to finish leaving first.
            try? await Task.sleep(for: .milliseconds(500))
            if !Task.isCancelled { asksPersona = true }
        }
        .sheet(isPresented: $asksPersona, onDismiss: { Task { await runtime.answerPersonaAsk(nil) } }) {
            PersonaAskSheet(subject: subject)
                .environment(runtime)
                .paletteStyled(palette)
        }
        .sheet(isPresented: messageMenuBinding) {
            if let request = runtime.messageMenu {
                MessageMenu(request: request)
                    .environment(runtime)
                    .paletteStyled(palette)
            }
        }
        .sheet(isPresented: actionMenuBinding) {
            if let menu = runtime.actionMenu {
                ActionSheet(opened: menu, title: menu.title, close: { runtime.actionMenu = nil }) { _ in EmptyView() }
                    .environment(runtime)
                    .paletteStyled(palette)
                    .presentationDetents([.medium, .large])
            }
        }
        .onAppear {
            if !isOpen && runtime.requestedSubject != subject {
                Task { await runtime.open(subject) }
            }
        }
        .onDisappear { runtime.actionMenu = nil }
        .task(id: insets) {
            runtime.setTranscriptInsets(top: insets.top, bottom: insets.bottom)
        }
    }

    private var transcript: some View {
        ZStack {
            ServerBackground()
            RetainedWebView(placement: runtime.placement)
                // Measured before the page reaches under the bars: outside of that modifier, SwiftUI reports the room between them.
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { pageFrame = $0 }
                // Beside the bars there can be a notch or, on iPhone Duo, the clock.
                .ignoresSafeArea(edges: .vertical)
                .accessibilityLabel(runtime.panel?.title ?? "Messages")
            // While SillyTavern asks who the user is here, it shows the chat already.
            if !isOpen && runtime.personaAsk?.subject != subject {
                TranscriptLoading()
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: isOpen)
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                if let panel = runtime.panel {
                    PanelBar(panel: panel)
                } else {
                    ConversationHeader(subject: subject, sheet: $sheet, stageOpen: Binding(
                        get: { showStage },
                        set: { stageOpen = $0 }
                    ))
                    if !navigator.wide && showStage {
                        StageView(subject: subject, layout: .band)
                            .frame(height: 240)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    if showsStatusLines {
                        StatusLines(typing: composerFocused)
                            .transition(.opacity)
                    }
                }
            }
            .animation(.snappy(duration: 0.28), value: showsStatusLines)
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { headerBottom = $0 }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // A dock of its own for each chat, so a draft, its cursor and the keyboard never carry over.
            // A panel of the page takes its room as well. The chat keeps its inset meanwhile, and with it its place.
            if runtime.panel == nil {
                Dock(subject: subject, thread: thread, sheet: $sheet, focused: $composerFocused)
                    .id(thread)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { dockTop = $0 }
            }
        }
    }

    private struct Insets: Equatable {
        var top: CGFloat
        var bottom: CGFloat
    }

    private var insets: Insets {
        guard pageFrame.height > 0 else { return Insets(top: 0, bottom: 0) }
        return Insets(
            top: max(0, (headerBottom - pageFrame.minY).rounded()),
            bottom: max(0, (pageFrame.maxY - dockTop).rounded())
        )
    }

    /// SillyTavern's question belongs to this chat, and no other sheet is in the way.
    private var personaQuestion: STPersonaAsk? {
        guard sheet == nil, let ask = runtime.personaAsk, ask.subject == subject, navigator.openChatSubject == subject else { return nil }
        return ask
    }

    private var actionMenuBinding: Binding<Bool> {
        Binding(
            get: { runtime.actionMenu != nil && navigator.openChatSubject == subject },
            set: { if !$0 { runtime.actionMenu = nil } }
        )
    }

    private var messageMenuBinding: Binding<Bool> {
        Binding(
            get: { runtime.messageMenu != nil && navigator.openChatSubject == subject },
            set: { if !$0 { runtime.messageMenu = nil } }
        )
    }
}

/// While SillyTavern switches to this chat: lines where the messages will be.
private struct TranscriptLoading: View {
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Spacer()
            ForEach(0..<4, id: \.self) { index in
                VStack(alignment: .leading, spacing: 8) {
                    RoundedRectangle(cornerRadius: 4).fill(palette.fill).frame(height: 11)
                    RoundedRectangle(cornerRadius: 4).fill(palette.fill).frame(height: 11)
                    RoundedRectangle(cornerRadius: 4).fill(palette.fill).frame(width: index.isMultiple(of: 2) ? 160 : 220, height: 11)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .frame(maxWidth: 680, maxHeight: .infinity, alignment: .bottomLeading)
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel("Loading chat")
    }
}

// MARK: - Header

private struct ConversationHeader: View {
    let subject: STSubject
    @Binding var sheet: ConversationSheet?
    @Binding var stageOpen: Bool
    @Environment(STRuntime.self) private var runtime
    @Environment(Navigator.self) private var navigator
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let name = runtime.name(of: subject)
        HStack(spacing: 4) {
            if showsBack {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold))
                        Text(backLabel).font(palette.font(.body)).lineLimit(1)
                    }
                    .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Back to \(backLabel)")
            }
            Button {
                stageOpen.toggle()
            } label: {
                AvatarView(url: runtime.avatarURL(of: subject), loader: runtime.images, name: name, width: 36)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Show or hide the character stage")
            Button {
                sheet = .chats
            } label: {
                VStack(alignment: .leading, spacing: 1) {
                    Text(name).font(palette.font(.section)).lineLimit(1)
                    HStack(spacing: 3) {
                        Text(runtime.chat.name ?? " ").lineLimit(1)
                        Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
                            .opacity(runtime.chat.name == nil ? 0 : 1)
                    }
                    .font(palette.font(.meta))
                    .foregroundStyle(palette.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chat-title")
            .accessibilityLabel("\(name), \(runtime.chat.name ?? ""). Chats, search and profile")
            Button {
                sheet = .ai
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 18, weight: .medium))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Model and sampler")
        }
        .padding(.horizontal, 8)
        .bar(.top)
    }

    private var showsBack: Bool { !navigator.wide || navigator.path.count > 1 }

    private var backLabel: String {
        if navigator.path.count > 1 { return "Back" }
        return navigator.tab == .library ? "Library" : "Chats"
    }
}

// MARK: - Stage

/// The character's art: a band above the chat on phones, a column beside it on wide layouts.
/// A character with expression sprites stands on a quiet backdrop and follows the mood SillyTavern's
/// Character Expressions picks for each reply, named on the plate; without sprites the stage shows the card art.
struct StageView: View {
    enum Layout { case band, column }
    let subject: STSubject
    let layout: Layout
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        plate
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .background {
                ZStack {
                    art
                    LinearGradient(colors: [.clear, sprite == nil ? .black.opacity(0.55) : palette.background], startPoint: .center, endPoint: .bottom)
                        .allowsHitTesting(false)
                }
                .clipped()
                // Beside the chat the art reaches the edges of the screen, as the chat does.
                .ignoresSafeArea(.container, edges: layout == .column ? .vertical : [])
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityIdentifier("stage")
    }

    private var plate: some View {
        let textColor: Color = sprite == nil ? .white : palette.text
        return VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(runtime.name(of: subject)).font(palette.font(.section)).foregroundStyle(textColor)
                if let expression = sprite?.expression, !expression.isEmpty {
                    Text(expression)
                        .font(palette.font(.meta).weight(.medium))
                        .foregroundStyle(textColor)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(palette.fill))
                        .contentTransition(.opacity)
                }
            }
            if let chat = runtime.chat.name {
                Text(chat).font(palette.font(.meta)).foregroundStyle(textColor.opacity(0.8)).lineLimit(1)
            }
        }
        .padding(12)
        .animation(.easeInOut(duration: 0.25), value: sprite?.expression)
    }

    @ViewBuilder private var art: some View {
        switch subject {
        case .character(let avatar):
            image(avatar)
        case .group:
            let members = runtime.chat.groupMembers.isEmpty ? (runtime.group(groupID)?.members ?? []) : runtime.chat.groupMembers
            HStack(spacing: 1) {
                ForEach(members.prefix(layout == .column ? 2 : 3), id: \.self) { image($0) }
            }
        }
    }

    /// The one-to-one character's current sprite. Group members show theirs in their own slot.
    private var sprite: STExpression? {
        guard case .character(let avatar) = subject else { return nil }
        return runtime.chat.expression(of: runtime.character(avatar)?.name)
    }

    private var accessibilityLabel: String {
        let name = runtime.name(of: subject)
        guard let expression = sprite?.expression, !expression.isEmpty else { return "Character stage, \(name)" }
        return "Character stage, \(name), \(expression)"
    }

    private var groupID: String? {
        if case .group(let id) = subject { return id }
        return nil
    }

    @ViewBuilder private func image(_ avatar: String) -> some View {
        if let sprite = runtime.chat.expression(of: runtime.character(avatar)?.name),
           let url = runtime.images.url(forServerPath: sprite.imageSrc) {
            // A sprite stands on a quiet backdrop rather than a card scene, as in the design.
            ServerImage(url: url, loader: runtime.images, contentMode: .fit) { Color.clear }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.top, 8)
                .background(LinearGradient(colors: [palette.surface, palette.background], startPoint: .top, endPoint: .bottom))
                .clipped()
        } else {
            ServerImage(url: runtime.images.characterArt(file: avatar), loader: runtime.images) { palette.fill }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .clipped()
        }
    }
}

// MARK: - Dock: swipe bar, Quick Replies, composer

private struct Dock: View {
    let subject: STSubject
    /// The chat this dock writes to, or nil while SillyTavern is still opening it.
    let thread: STThread?
    @Binding var sheet: ConversationSheet?
    @Binding var focused: Bool
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette
    @State private var selection: TextSelection?
    @FocusState private var fieldFocused: Bool

    /// The chat's draft. The runtime keeps it, so it survives leaving the chat and is cleared only once sent.
    private var text: Binding<String> {
        Binding(
            get: { thread.flatMap { runtime.drafts[$0] } ?? "" },
            set: { value in
                guard let thread else { return }
                runtime.drafts[thread] = value.isEmpty ? nil : value
            }
        )
    }

    private var isReady: Bool { runtime.phase == .ready && thread != nil }

    var body: some View {
        VStack(spacing: 8) {
            Suggestions(text: text, selection: $selection)
            actionRow
                .disabled(!isReady)
            if fieldFocused { KeyRow(text: text, selection: $selection) }
            if !runtime.chat.attachments.isEmpty { AttachmentStrip(attachments: runtime.chat.attachments) }
            composer
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .bar(.bottom)
        .frame(maxWidth: .infinity)
        .onChange(of: fieldFocused) { _, value in focused = value }
        .animation(.snappy(duration: 0.22), value: fieldFocused)
        .animation(.snappy(duration: 0.22), value: runtime.chat.attachments)
    }

    // MARK: Swipe bar and Quick Replies

    private var actionRow: some View {
        HStack(spacing: 8) {
            if runtime.chat.replyMissing {
                // Stopped, deleted or never asked for. After a failure the page offers this itself.
                if !runtime.chat.generating, !runtime.chat.replyFailed {
                    chip(label: "Get a reply", systemImage: "sparkles") {
                        Task { await runtime.getReply() }
                    }
                }
            } else if let last = runtime.chat.last, !last.isUser {
                SwipeBar(last: last)
            }
            Spacer(minLength: 0)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    if runtime.chat.groupId != nil {
                        chip(label: speakerLabel, systemImage: "person.2") { sheet = .speaker }
                            .accessibilityLabel("Who answers next: \(speakerLabel)")
                    }
                    ForEach(pinned, id: \.key) { reply in
                        chip(label: reply.label, systemImage: nil) {
                            Task { await runtime.runQuickReply(reply) }
                        }
                    }
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            Button {
                sheet = .tray
            } label: {
                Image(systemName: "square.grid.2x2")
                    .font(.system(size: 16, weight: .medium))
                    .frame(width: 40, height: 36)
                    .background(RoundedRectangle(cornerRadius: palette.buttonRadius, style: .continuous).fill(palette.fill))
            }
            .accessibilityLabel("All Quick Replies")
        }
        .frame(minHeight: 44)
    }

    private var speakerLabel: String {
        guard let speaker = runtime.nextSpeaker, runtime.chat.groupMembers.contains(speaker) else { return "Auto" }
        let name = runtime.character(speaker)?.name ?? speaker
        return name.split(separator: " ").first.map(String.init) ?? name
    }

    private var pinned: [STQuickReply] {
        Array(runtime.quickReplies.flatMap(\.replies).filter(\.pinned).prefix(2))
    }

    private func chip(label: String, systemImage: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let systemImage { Image(systemName: systemImage).font(.system(size: 13)) }
                Text(label).font(palette.font(.meta).weight(.semibold)).lineLimit(1)
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(RoundedRectangle(cornerRadius: palette.buttonRadius, style: .continuous).fill(palette.fill))
        }
        .buttonStyle(.plain)
    }

    // MARK: Composer

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Button {
                sheet = .tools
            } label: {
                Image(systemName: palette.isSillyTavern ? "line.3.horizontal" : "plus")
                    .font(.system(size: 19, weight: .medium))
                    .frame(width: 40, height: 44)
            }
            .accessibilityLabel("Add and open: attachments, tools and SillyTavern")

            // What the user has typed stays while the server is away; sending waits for it.
            TextField(runtime.phase == .ready ? "Message \(addressee)" : "Waiting for the server…", text: text, selection: $selection, axis: .vertical)
                .font(palette.font(.message))
                .lineLimit(1...7)
                .focused($fieldFocused)
                .textInputAutocapitalization(.sentences)
                // Commands are not prose.
                .autocorrectionDisabled(text.wrappedValue.hasPrefix("/"))
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(palette.fill))
                .accessibilityIdentifier("composer")
                .disabled(!isReady)
                .onChange(of: text.wrappedValue) { _, value in
                    // Sent: the old cursor lies outside the empty field.
                    if value.isEmpty { selection = nil }
                }
                // The page wrote the text, so the old cursor may lie outside it.
                .onChange(of: runtime.pageDrafts) { selection = nil }

            Button(action: sendOrStop) {
                Image(systemName: runtime.chat.generating ? "stop.fill" : (palette.isSillyTavern ? "paperplane.fill" : "arrow.up"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(palette.isSillyTavern ? palette.text : .white)
                    .frame(width: 40, height: 40)
                    .background {
                        if !palette.isSillyTavern { Circle().fill(palette.accent) }
                    }
                    .frame(height: 44)
                    .contentTransition(.symbolEffect(.replace))
            }
            .disabled(!isReady || (runtime.sending && !runtime.chat.generating))
            .accessibilityLabel(runtime.chat.generating ? "Stop" : "Send")
            .accessibilityIdentifier("send")
        }
    }

    private var addressee: String {
        let name = runtime.name(of: subject)
        if case .group = subject { return name }
        return name.shortName
    }

    private func sendOrStop() {
        if runtime.chat.generating {
            Task { await runtime.stop() }
            return
        }
        guard let thread else { return }
        Task { await runtime.sendDraft(in: thread) }
    }
}

/// The files waiting in SillyTavern's send form. They go out with the next message; Remove clears
/// them all, as SillyTavern's own form does.
private struct AttachmentStrip: View {
    let attachments: [STAttachment]
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "paperclip")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(palette.secondary)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(palette.font(.meta).weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(size)
                    .font(palette.font(.meta))
                    .foregroundStyle(palette.secondary)
            }
            Spacer(minLength: 0)
            Button {
                Task { await runtime.clearAttachments() }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(palette.tertiary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(attachments.count == 1 ? "Remove the attachment" : "Remove the attachments")
        }
        .padding(.leading, 12)
        .frame(minHeight: 44)
        .background(RoundedRectangle(cornerRadius: palette.buttonRadius, style: .continuous).fill(palette.fill))
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("attachments")
    }

    private var title: String {
        attachments.count == 1 ? attachments[0].name : "\(attachments.count) files"
    }

    private var size: String {
        let bytes = Int64(attachments.reduce(0) { $0 + $1.size })
        return "Goes with your next message · " + ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

/// Previous, the counter, next and New for the last reply; Greeting instead of New on the opener.
private struct SwipeBar: View {
    let last: STLastMessage
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        let busy = runtime.chat.generating
        let count = max(last.swipeCount, 1)
        HStack(spacing: 0) {
            Button {
                Task { await runtime.swipe(.left) }
            } label: {
                Image(systemName: "chevron.left").frame(width: 36, height: 36)
            }
            .disabled(busy || last.swipeId <= 0)
            .accessibilityLabel("Previous")
            Text("\(last.swipeId + 1) / \(count)")
                .font(palette.font(.meta).monospacedDigit())
                .foregroundStyle(palette.secondary)
                .frame(minWidth: 40)
                .accessibilityLabel("\(last.isGreeting ? "Greeting" : "Alternative") \(last.swipeId + 1) of \(count)")
            Button {
                Task { await runtime.swipe(.right) }
            } label: {
                Image(systemName: "chevron.right").frame(width: 36, height: 36)
            }
            .disabled(busy || last.swipeId >= count - 1)
            .accessibilityLabel("Next")
            if last.isGreeting {
                Text("Greeting")
                    .font(palette.font(.meta))
                    .foregroundStyle(palette.tertiary)
                    .padding(.leading, 6)
            } else {
                Button {
                    Task { await runtime.newSwipe() }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                        Text("New").font(palette.font(.meta).weight(.semibold))
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 32)
                    .background(RoundedRectangle(cornerRadius: palette.buttonRadius, style: .continuous).fill(palette.fill))
                }
                .buttonStyle(.plain)
                .disabled(busy || runtime.phase != .ready)
                .accessibilityLabel("New swipe")
                .padding(.leading, 4)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(last.isGreeting ? "Greetings" : "Alternatives for the last reply")
    }
}

/// The keys the phone keyboard makes awkward: roleplay asterisks, quotes, commands and macros.
private struct KeyRow: View {
    @Binding var text: String
    @Binding var selection: TextSelection?
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 6) {
            key("*…*", label: "Actions in asterisks") { insert("*", "*") }
            key("\"…\"", label: "Quotation marks") { insert("\"", "\"") }
            key("/", label: "Slash command") { insert("/", "") }
            key("{{ }}", label: "Macro") { insert("{{", "}}") }
            Spacer(minLength: 0)
        }
    }

    private func key(_ title: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(palette.font(.command))
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(RoundedRectangle(cornerRadius: palette.fieldRadius, style: .continuous).fill(palette.fill))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    /// Wraps the selection (or inserts at the cursor) and leaves the cursor inside the pair.
    private func insert(_ open: String, _ close: String) {
        var range = text.endIndex..<text.endIndex
        if let selection, case .selection(let selected) = selection.indices {
            range = selected
        }
        let selected = String(text[range])
        let offset = text.distance(from: text.startIndex, to: range.lowerBound)
        text.replaceSubrange(range, with: open + selected + close)
        let cursor = text.index(text.startIndex, offsetBy: offset + open.count + selected.count)
        selection = TextSelection(insertionPoint: cursor)
    }
}

/// Compact `/` and `{{` autocomplete from SillyTavern's own command and macro registries.
private struct Suggestions: View {
    @Binding var text: String
    @Binding var selection: TextSelection?
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        let items = suggestions
        if !items.isEmpty {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(items) { item in
                        Button {
                            apply(item)
                        } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text(item.title).font(palette.font(.command)).foregroundStyle(palette.accent)
                                Text(item.help)
                                    .font(palette.font(.meta))
                                    .foregroundStyle(palette.secondary)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 40)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxHeight: 200)
            .fixedSize(horizontal: false, vertical: true)
            .panel()
            .accessibilityLabel(items.first?.kind == .command ? "Commands" : "Macros")
        }
    }

    private struct Item: Identifiable {
        enum Kind { case command, macro }
        let kind: Kind
        let name: String
        let help: String
        var id: String { name }
        var title: String { kind == .command ? "/\(name)" : "{{\(name)}}" }
    }

    private var suggestions: [Item] {
        if text.hasPrefix("/"), !text.contains(where: \.isWhitespace) {
            let query = text.dropFirst().lowercased()
            return runtime.commands
                .filter { query.isEmpty || $0.name.lowercased().hasPrefix(query) || $0.aliases.contains { $0.lowercased().hasPrefix(query) } }
                .prefix(8)
                .map { Item(kind: .command, name: $0.name, help: plain($0.help)) }
        }
        if let open = text.range(of: "{{", options: .backwards) {
            let tail = text[open.upperBound...]
            guard !tail.contains("}"), !tail.contains(where: \.isWhitespace) else { return [] }
            let query = tail.lowercased()
            return runtime.macros
                .filter { query.isEmpty || $0.name.lowercased().hasPrefix(query) }
                .prefix(8)
                .map { Item(kind: .macro, name: $0.name, help: plain($0.help)) }
        }
        return []
    }

    private func apply(_ item: Item) {
        switch item.kind {
        case .command:
            text = "/\(item.name) "
        case .macro:
            if let open = text.range(of: "{{", options: .backwards) {
                text.replaceSubrange(open.lowerBound..<text.endIndex, with: "{{\(item.name)}}")
            }
        }
        selection = TextSelection(insertionPoint: text.endIndex)
    }

    private func plain(_ help: String) -> String {
        help.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "\n", with: " ")
    }
}
