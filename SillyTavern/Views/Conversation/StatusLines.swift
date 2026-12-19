import SwiftUI
import UIKit

/// What extensions keep in view, below the header: one line with the first of them, which unfolds to all.
///
/// A single line that fits has nothing to unfold, so a tap uses it. Otherwise the first tap shows the rest.
struct StatusLines: View {
    /// The keyboard needs the room, so the lines fold up.
    var typing: Bool
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var unfolded = false
    @State private var listHeight: CGFloat = 0
    @State private var isUsing = false
    /// More buttons that using a line opened.
    @State private var menu: STActionMenu?

    private var lines: [STStatusLine] { runtime.statusLines }

    var body: some View {
        Group {
            if unfolded {
                list.transition(.opacity)
            } else if let first = lines.first {
                folded(first).transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bar(.top)
        .clipped()
        .disabled(isUsing || runtime.phase != .ready)
        .animation(reduceMotion ? nil : .snappy(duration: 0.28), value: unfolded)
        .animation(reduceMotion ? nil : .snappy(duration: 0.28), value: lines)
        .onChange(of: typing) { _, typing in
            if typing { unfolded = false }
        }
        .sheet(isPresented: Binding(get: { menu != nil }, set: { if !$0 { menu = nil } })) {
            if let menu {
                ActionSheet(opened: menu, title: menu.title, close: { self.menu = nil }) { _ in EmptyView() }
                    .environment(runtime)
                    .paletteStyled(palette)
                    .presentationDetents([.medium, .large])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("status-lines")
    }

    // MARK: Folded

    @ViewBuilder private func folded(_ line: STStatusLine) -> some View {
        if lines.count > 1 {
            unfoldButton(line)
        } else {
            ViewThatFits(in: .horizontal) {
                usable(line) {
                    row(line) {
                        Text(line.text).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    }
                }
                unfoldButton(line)
            }
        }
    }

    private func unfoldButton(_ line: STStatusLine) -> some View {
        Button {
            unfolded = true
        } label: {
            HStack(spacing: 0) {
                row(line, showsUse: false) { Text(line.text).lineLimit(1) }
                HStack(spacing: 3) {
                    if lines.count > 1 { Text("+\(lines.count - 1)").monospacedDigit() }
                    Image(systemName: "chevron.down").font(.system(size: 11, weight: .semibold)).frame(width: 14)
                }
                .font(palette.font(.meta))
                .foregroundStyle(palette.secondary)
                .padding(.trailing, 15)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(lines.count > 1 ? "\(line.label): \(line.text), and \(lines.count - 1) more" : "\(line.label): \(line.text)")
        .accessibilityHint("Shows everything extensions keep in view")
    }

    // MARK: Unfolded

    private var list: some View {
        HStack(alignment: .top, spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(lines) { line in
                        if line.id != lines.first?.id {
                            Rectangle().fill(palette.separator).frame(height: 1).padding(.leading, 43)
                        }
                        usable(line) {
                            row(line) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(line.label).font(palette.font(.meta)).foregroundStyle(palette.secondary)
                                    Text(line.text).fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(.vertical, 6)
                            }
                        }
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { listHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(listHeight, 260))
            Button {
                unfolded = false
            } label: {
                Image(systemName: "chevron.up")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Show only one line")
        }
    }

    // MARK: Lines

    private func row(_ line: STStatusLine, showsUse: Bool = true, @ViewBuilder text: () -> some View) -> some View {
        HStack(spacing: 9) {
            Group {
                if let icon = line.icon.flatMap({ UIImage(data: $0, scale: 3) }) {
                    Image(uiImage: icon).renderingMode(.template).resizable().scaledToFit()
                } else {
                    Image(systemName: "puzzlepiece.extension").font(.system(size: 14))
                }
            }
            .foregroundStyle(palette.secondary)
            .frame(width: 18, height: 18)
            text().font(palette.font(.note))
            Spacer(minLength: 0)
            if showsUse && line.runs {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.tertiary)
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 44)
    }

    /// The line as a button if a tap does something, and as plain text otherwise.
    @ViewBuilder private func usable(_ line: STStatusLine, @ViewBuilder content: () -> some View) -> some View {
        let label = "\(line.label): \(line.text)"
        let shown = content()
        if line.runs {
            Button {
                use(line)
            } label: {
                shown.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        } else {
            shown
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label)
        }
    }

    private func use(_ line: STStatusLine) {
        isUsing = true
        unfolded = false
        Task {
            let result = await runtime.use(line)
            isUsing = false
            switch result?.opens {
            case .menu: menu = result?.menu
            case .files: await runtime.openHeldFilePicker()
            case .drawer: runtime.openFull()
            default: break
            }
        }
    }
}
