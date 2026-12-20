import Observation
import SwiftUI

/// A screen pushed on a navigation stack.
enum Route: Hashable {
    case profile(STSubject)
    case chat(STSubject)
}

/// Where the user is in the app: the tab, each stack, and the open sheets.
///
/// Phones keep one stack per tab. Wide layouts (iPad, the open Duo, large iPhones in landscape)
/// keep the list in its own column and use one detail stack beside it.
@MainActor
@Observable
final class Navigator {
    enum Tab: Hashable { case chats, library }

    var tab: Tab = .chats
    var chatsPath: [Route] = []
    var libraryPath: [Route] = []
    var detailPath: [Route] = []
    /// Opening the Duo, turning a large iPhone or resizing a window changes the layout. What was open stays open.
    var wide = false {
        didSet {
            guard wide != oldValue else { return }
            if wide {
                detailPath = tab == .chats ? chatsPath : libraryPath
                // The list can switch tabs meanwhile, and then this one would bring an old chat back.
                if tab == .chats { chatsPath = [] } else { libraryPath = [] }
            } else if tab == .chats {
                chatsPath = detailPath
            } else {
                libraryPath = detailPath
            }
        }
    }
    var showSettings = false

    /// The stack the current layout pushes onto.
    var path: [Route] {
        get {
            if wide { return detailPath }
            return tab == .chats ? chatsPath : libraryPath
        }
        set {
            if wide { detailPath = newValue } else if tab == .chats { chatsPath = newValue } else { libraryPath = newValue }
        }
    }

    /// Shows a screen. From the list of a wide layout it replaces the detail column; elsewhere it pushes.
    func show(_ route: Route, fromList: Bool = false) {
        if wide && fromList {
            detailPath = [route]
            return
        }
        if path.last == route { return }
        path.append(route)
    }

    /// Keeps the chat screen on the chat SillyTavern really has open: after full SillyTavern, a command or a
    /// refused switch it can be another one, or none.
    func follow(_ subject: STSubject?) {
        guard let shown = openChatSubject, shown != subject else { return }
        path.removeLast()
        if let subject { path.append(.chat(subject)) }
    }

    /// The chat screen currently on top, if any.
    var openChatSubject: STSubject? {
        if case .chat(let subject) = path.last { return subject }
        return nil
    }
}
