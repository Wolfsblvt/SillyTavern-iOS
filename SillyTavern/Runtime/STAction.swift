import Foundation

/// A button an extension added to SillyTavern's menus, as the page lists it. The label is shown, never interpreted.
struct STAction: Decodable, Equatable, Identifiable, Sendable {
    /// The adapter's name for the button. It is good for as long as the button is in the page.
    var key: String
    var label: String
    /// The button's own icon, drawn by the page as a PNG: only its shape counts. 72 pixels square.
    var icon: Data?

    var id: String { key }
}

/// What using a button opened.
struct STActionResult: Decodable, Equatable, Sendable {
    enum Opens: String, Sendable {
        case nothing, menu, popup, panel, files, drawer
    }

    var opens: Opens
    var menu: STActionMenu?

    private enum CodingKeys: String, CodingKey { case opens, title, items }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        opens = Opens(rawValue: try container.decode(String.self, forKey: .opens)) ?? .nothing
        if opens == .menu {
            menu = STActionMenu(
                title: try container.decode(String.self, forKey: .title),
                items: try container.decode([STAction].self, forKey: .items)
            )
        }
    }
}

/// More buttons behind a button.
struct STActionMenu: Equatable, Sendable {
    var title: String
    var items: [STAction]
}

/// A short text an extension keeps in view, such as the current task. The texts are shown, never interpreted.
struct STStatusLine: Decodable, Equatable, Identifiable, Sendable {
    var id: String
    /// What the line is about, usually the extension's name.
    var label: String
    var text: String
    /// Drawn by the page, as for a button.
    var icon: Data?
    /// A tap does something.
    var runs: Bool
}

/// A movable panel of SillyTavern or an extension, such as the Gallery. Its content stays in the page.
struct STPanel: Decodable, Equatable, Sendable {
    var title: String
}
