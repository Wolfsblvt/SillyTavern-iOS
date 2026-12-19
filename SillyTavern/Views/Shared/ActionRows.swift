import SwiftUI
import UIKit

/// Buttons of extensions as a group of rows. Without any, there is no group.
struct ActionRows: View {
    var title: String?
    let actions: [STAction]
    let use: (STAction) -> Void

    var body: some View {
        if !actions.isEmpty {
            RowGroup(title: title) {
                ForEach(actions) { action in
                    RowButton(
                        title: action.label,
                        systemImage: "puzzlepiece.extension",
                        icon: action.icon.flatMap { UIImage(data: $0, scale: 3) }
                    ) {
                        use(action)
                    }
                    .accessibilityIdentifier("extension-action")
                }
            }
        }
    }
}

/// A sheet that has rows for extensions' buttons among its own. A button with more buttons behind it turns the
/// sheet into a submenu; any other closes it, so that what the button opened is in view.
struct ActionSheet<Overview: View>: View {
    /// The message whose buttons to show, or nil for the chat's.
    var ref: Int?
    /// Starts with this submenu, when something other than a sheet opened it.
    var opened: STActionMenu?
    var title: String
    let close: () -> Void
    @ViewBuilder let overview: (ActionRows) -> Overview
    @Environment(STRuntime.self) private var runtime
    @State private var actions: [STAction] = []
    @State private var menus: [STActionMenu] = []
    @State private var isUsing = false
    /// A button closed the sheet. The page has folded up its menus by itself then, and may open another one.
    @State private var isDone = false

    var body: some View {
        ZStack {
            if let menu = menus.last ?? opened {
                PaletteSheet(title: menu.title, back: menus.isEmpty ? nil : back) {
                    ActionRows(actions: menu.items, use: use)
                }
                .id(menus.count)
                .transition(.move(edge: .trailing))
            } else {
                overview(ActionRows(title: title, actions: actions, use: use))
            }
        }
        .allowsHitTesting(!isUsing)
        .task { if opened == nil { actions = await runtime.actions(ref: ref) } }
        .onDisappear {
            // Swiped away with a submenu open: it folds up in the page too.
            if !isDone, opened != nil || !menus.isEmpty { Task { await runtime.closeActionMenus(all: true) } }
        }
    }

    private func back() {
        withAnimation(.snappy) { _ = menus.popLast() }
        Task { await runtime.closeActionMenus() }
    }

    private func use(_ action: STAction) {
        isUsing = true
        Task {
            let result = await runtime.use(action)
            isUsing = false
            if let menu = result?.menu {
                withAnimation(.snappy) { menus.append(menu) }
                return
            }
            isDone = result != nil
            close()
            guard result?.opens == .files || result?.opens == .drawer else { return }
            // Both are presented from the screen below.
            await STRuntime.sheetsHaveLeft()
            if result?.opens == .files {
                await runtime.openHeldFilePicker()
            } else {
                runtime.openFull()
            }
        }
    }
}

/// The app's bar above a panel of the page, in place of the conversation's header.
struct PanelBar: View {
    let panel: STPanel
    @Environment(STRuntime.self) private var runtime

    var body: some View {
        SheetHeader(title: panel.title)
            .environment(\.closeSheet, { Task { await runtime.closePanel() } })
            .bar(.top)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("panel-bar")
    }
}
