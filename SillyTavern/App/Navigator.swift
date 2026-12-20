import Observation
import SwiftUI

/// How the app uses the room it has (docs/design/experience.md, "Devices").
enum AppLayout: Equatable {
    /// One stack of screens, as on an iPhone or the closed Duo.
    case phone
    /// The same with more room: the open Duo held upright, half an iPad.
    case tall
    /// The character or the list beside the chat: the open Duo, a large iPhone on its side, an upright iPad.
    case wide
    /// The list, the chat and the character: an iPad on its side.
    case columns

    /// The list keeps a column of its own, beside one stack.
    var isWide: Bool { self == .wide || self == .columns }

    init(window: CGSize, isRegular: Bool) {
        if !isRegular {
            self = .phone
        } else if window.width >= 1100 {
            self = .columns
        } else if window.width > window.height || window.width >= 700 {
            self = .wide
        } else {
            self = .tall
        }
    }
}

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
    var layout = AppLayout.phone {
        didSet {
            guard wide != oldValue.isWide else { return }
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
    var wide: Bool { layout.isWide }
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
