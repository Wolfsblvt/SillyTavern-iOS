import SwiftUI
import UIKit

/// A titled group of rows on a tint panel, as the mockup's settings and sheets draw them.
struct RowGroup<Content: View>: View {
    var title: String?
    @ViewBuilder var content: () -> Content
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(palette.font(.meta).weight(.semibold))
                    .textCase(.uppercase)
                    .foregroundStyle(palette.secondary)
                    .padding(.horizontal, 4)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: 0) {
                Group(subviews: content()) { subviews in
                    ForEach(Array(subviews.enumerated()), id: \.offset) { index, subview in
                        subview
                        if index < subviews.count - 1 {
                            Rectangle().fill(palette.separator).frame(height: 1).padding(.leading, 16)
                        }
                    }
                }
            }
            .panel()
        }
    }
}

/// A row's text: a title and an optional line below it.
struct RowText: View {
    var title: String
    var subtitle: String?
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(palette.font(.body))
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle).font(palette.font(.meta)).foregroundStyle(palette.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A tappable row with an optional leading symbol and a trailing accessory.
struct RowButton<Trailing: View>: View {
    var title: String
    var subtitle: String?
    var systemImage: String?
    /// An icon from the page, in place of the symbol. Only its shape counts.
    var icon: UIImage?
    var tinted = false
    var role: ButtonRole?
    var action: () -> Void
    @ViewBuilder var trailing: () -> Trailing
    @Environment(\.palette) private var palette

    var body: some View {
        Button(role: role, action: action) {
            HStack(spacing: 12) {
                if let icon {
                    Image(uiImage: icon)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundStyle(tinted ? palette.accent : palette.secondary)
                        .accessibilityHidden(true)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 17))
                        .frame(width: 24)
                        .foregroundStyle(tinted ? palette.accent : palette.secondary)
                }
                RowText(title: title, subtitle: subtitle)
                    .foregroundStyle(role == .destructive ? palette.danger : tinted ? palette.accent : palette.text)
                trailing()
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

extension RowButton where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, systemImage: String? = nil, icon: UIImage? = nil, tinted: Bool = false, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.init(title: title, subtitle: subtitle, systemImage: systemImage, icon: icon, tinted: tinted, role: role, action: action) { EmptyView() }
    }
}

extension EnvironmentValues {
    /// Closes the sheet a row sits in. Full SillyTavern opens over everything, so a sheet closes first.
    @Entry var closeSheet: (() -> Void)? = nil
}

extension STRuntime {
    /// Opens full SillyTavern from wherever the user is, closing a sheet in the way first.
    func openFull(panel: String?, closing closeSheet: (() -> Void)?) {
        guard let closeSheet else {
            openFull(panel: panel)
            return
        }
        closeSheet()
        Task {
            await Self.sheetsHaveLeft()
            openFull(panel: panel)
        }
    }

    /// What is presented while a sheet is still leaving can end up inside that sheet, so this waits until it is gone.
    static func sheetsHaveLeft() async {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        // A sheet that stays, whatever the reason, must not keep the user from what they asked for.
        for _ in 0..<60 where windows.contains(where: { $0.rootViewController?.presentedViewController != nil }) {
            try? await Task.sleep(for: .milliseconds(50))
        }
    }
}

/// A row that opens a SillyTavern panel in full SillyTavern.
struct SillyTavernRow: View {
    var title: String
    var subtitle: String?
    var systemImage: String
    var panel: String?
    @Environment(STRuntime.self) private var runtime
    @Environment(\.closeSheet) private var closeSheet

    var body: some View {
        RowButton(title: title, subtitle: subtitle, systemImage: systemImage) {
            runtime.openFull(panel: panel, closing: closeSheet)
        } trailing: {
            OpensInSillyTavern()
        }
    }
}

/// A row that picks one value, marked with a check.
struct ChoiceRow<Leading: View>: View {
    var title: String
    var subtitle: String?
    var selected: Bool
    var unread = false
    var action: () -> Void
    @ViewBuilder var leading: () -> Leading
    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(palette.accent)
                    .opacity(selected ? 1 : 0)
                    .frame(width: 20)
                leading()
                RowText(title: title, subtitle: subtitle)
                if unread { UnreadDot() }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

extension ChoiceRow where Leading == EmptyView {
    init(title: String, subtitle: String? = nil, selected: Bool, unread: Bool = false, action: @escaping () -> Void) {
        self.init(title: title, subtitle: subtitle, selected: selected, unread: unread, action: action) { EmptyView() }
    }
}

/// A message the user hasn't seen yet.
struct UnreadDot: View {
    @Environment(\.palette) private var palette

    var body: some View {
        Circle()
            .fill(palette.accent)
            .frame(width: 10, height: 10)
            .accessibilityElement()
            .accessibilityLabel("New message")
    }
}

/// A labelled segmented choice inside a row group.
struct SegmentRow<Value: Hashable>: View {
    var title: String
    @Binding var selection: Value
    var options: [(Value, String)]
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 12) {
            Text(title).font(palette.font(.body))
            Spacer(minLength: 8)
            Picker(title, selection: $selection) {
                ForEach(options, id: \.0) { option in
                    Text(option.1).tag(option.0)
                }
            }
            .pickerStyle(.segmented)
            .fixedSize()
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
    }
}

/// A switch row; SillyTavern's square checkbox in the SillyTavern look.
struct ToggleRow: View {
    var title: String
    var subtitle: String?
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            RowText(title: title, subtitle: subtitle)
        }
        .toggleStyle(PaletteToggleStyle())
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
    }
}

/// The search field at the top of lists and sheets.
struct SearchField: View {
    var placeholder: String
    @Binding var text: String
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(palette.tertiary)
            TextField(placeholder, text: $text)
                .font(palette.font(.body))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(palette.tertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 40)
        .background(RoundedRectangle(cornerRadius: palette.fieldRadius, style: .continuous).fill(palette.fill))
    }
}

/// A sheet's top bar: optional back, the title, and Done.
struct SheetHeader: View {
    var title: String
    var back: (() -> Void)?
    var closeLabel = "Done"
    @Environment(\.dismiss) private var dismiss
    @Environment(\.closeSheet) private var closeSheet
    @Environment(\.palette) private var palette

    var body: some View {
        HStack {
            if let back {
                Button(action: back) {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold))
                }
                .accessibilityLabel("Back")
                .frame(width: 44, height: 44)
            } else {
                Color.clear.frame(width: 44, height: 44)
            }
            Spacer()
            Text(title).font(palette.font(.section)).lineLimit(1)
            Spacer()
            Button(closeLabel) { (closeSheet ?? { dismiss() })() }
                .font(palette.font(.body).weight(.semibold))
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.horizontal, 8)
    }
}

/// A sheet in the palette's surface, scrolling its content under a header.
struct PaletteSheet<Content: View>: View {
    var title: String
    var back: (() -> Void)?
    var closeLabel = "Done"
    @ViewBuilder var content: () -> Content
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Environment(\.closeSheet) private var inheritedClose

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: title, back: back, closeLabel: closeLabel)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    content()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .padding(.top, 8)
        .environment(\.closeSheet, inheritedClose ?? { dismiss() })
        .presentationBackground {
            if palette.isSillyTavern {
                ZStack {
                    Rectangle().fill(.ultraThinMaterial)
                    palette.surface
                }
            } else {
                Color(uiColor: .systemGroupedBackground)
            }
        }
        .presentationCornerRadius(16)
        .presentationDragIndicator(.visible)
    }
}

/// Fine print under a group.
struct FinePrint: View {
    var text: String
    @Environment(\.palette) private var palette

    var body: some View {
        Text(text)
            .font(palette.font(.meta))
            .foregroundStyle(palette.secondary)
            .padding(.horizontal, 4)
    }
}

/// A transient message at the bottom of the screen, with an optional action.
struct Toast: View {
    var text: String
    var actionTitle: String?
    var action: (() -> Void)?
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 12) {
            Text(text).font(palette.font(.body)).lineLimit(3)
            if let actionTitle, let action {
                Spacer(minLength: 8)
                Button(actionTitle, action: action)
                    .font(palette.font(.body).weight(.semibold))
                    .foregroundStyle(palette.accent)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .panel()
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }
}

extension String {
    /// What to call a character where there is little room: the first name, without a title before it.
    var shortName: String {
        let name = replacingOccurrences(of: #"^(Professor|Captain|Sister|Dr\.|The) "#, with: "", options: .regularExpression)
        return name.split(separator: " ").first.map(String.init) ?? self
    }
}

enum RelativeTime {
    /// "now", "14:05", "Tue", "3 Mar": a chat list's time column.
    static func short(_ milliseconds: Double?) -> String {
        guard let milliseconds else { return "" }
        let date = Date(timeIntervalSince1970: milliseconds / 1000)
        let calendar = Calendar.current
        if abs(date.timeIntervalSinceNow) < 60 { return "now" }
        if calendar.isDateInToday(date) { return date.formatted(date: .omitted, time: .shortened) }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        if let days = calendar.dateComponents([.day], from: date, to: .now).day, days < 7 {
            return date.formatted(.dateTime.weekday(.abbreviated))
        }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}
