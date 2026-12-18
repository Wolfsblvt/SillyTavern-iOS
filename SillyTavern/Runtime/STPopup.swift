import Foundation

/// A popup of SillyTavern, or of an extension, that waits for an answer.
struct STPopup: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    /// What the app needs to draw it, or nil when the page has to show it itself (pictures, links, forms).
    var native: Content?

    struct Content: Decodable, Equatable, Sendable {
        var blocks: [Block]
        var fields: [Field]
        var buttons: [Button]
        /// The text starts at the leading edge instead of being centred.
        var leading: Bool
        /// Why the popup didn't close, in SillyTavern's words.
        var notice: String?
        /// SillyTavern gives this popup more room than usual.
        var wide: Bool?

        /// The buttons from top to bottom: first the default one, last the one that cancels.
        var stackedButtons: [Button] {
            func rank(_ button: Button) -> Int { button.isCancel ? 2 : (button.isDefault ? 0 : 1) }
            return buttons.enumerated()
                .sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }
                .map(\.element)
        }
    }

    struct Block: Decodable, Equatable, Sendable {
        enum Style: String, Decodable, Sendable { case title, text, bullet, code }
        var style: Style
        var runs: [Run]

        /// The text with its emphasis. It is never read as Markdown.
        var attributed: AttributedString {
            runs.reduce(into: AttributedString()) { result, run in
                var part = AttributedString(run.text)
                var intent: InlinePresentationIntent = []
                if run.bold { intent.insert(.stronglyEmphasized) }
                if run.italic { intent.insert(.emphasized) }
                if run.code { intent.insert(.code) }
                if !intent.isEmpty { part.inlinePresentationIntent = intent }
                result += part
            }
        }
    }

    struct Run: Decodable, Equatable, Sendable {
        var text: String
        var bold: Bool
        var italic: Bool
        var code: Bool
    }

    struct Field: Decodable, Equatable, Sendable, Identifiable {
        enum Kind: String, Decodable, Sendable { case checkbox, text, multiline, number }
        var key: String
        var type: Kind
        var label: String?
        var hint: String?
        /// The text, or "true" and "false" for a checkbox.
        var value: String
        /// The page set this value itself, so it replaces what the app shows.
        var fromPage: Bool
        var rows: Int
        var disabled: Bool
        var focused: Bool

        var id: String { key }
    }

    struct Button: Decodable, Equatable, Sendable, Identifiable {
        var key: String
        var label: String
        var isDefault: Bool
        var isCancel: Bool
        var isDestructive: Bool

        var id: String { key }
    }
}

/// What SillyTavern, a Quick Reply or an extension made of the chat box.
struct STDraftChange: Decodable, Equatable, Sendable {
    var characterAvatar: String?
    var groupId: String?
    var chatId: String?
    var text: String
    /// The text the page had before, or nil when its text counts whatever the app has.
    var was: String?

    var thread: STThread? {
        guard let chatId else { return nil }
        if let groupId { return STThread(subject: .group(groupId), chatId: chatId) }
        if let characterAvatar { return STThread(subject: .character(characterAvatar), chatId: chatId) }
        return nil
    }

    /// The new draft. Words typed after the page last heard from the app stay at the end.
    func applied(to draft: String) -> String {
        guard let was, draft != was else { return text }
        if draft.hasPrefix(was) { return text + draft.dropFirst(was.count) }
        return text.isEmpty ? draft : text
    }
}
