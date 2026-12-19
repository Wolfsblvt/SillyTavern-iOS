import Foundation

// Shapes the injected companion adapter (Bridge/companion.js) sends to the app.
// They are projections of SillyTavern's own state; the app keeps no second copy of chats or settings.

struct STSnapshot: Decodable, Sendable {
    var version: String?
    var userHandle: String?
    var personas: STPersonas
    var theme: STThemeSettings
    var background: String?
    /// SillyTavern's "Auto-scroll chat" user setting.
    var autoScroll: Bool?
    var characters: [STCharacter]
    var groups: [STGroup]
    var tags: [STTag]
}

struct STPersona: Decodable, Identifiable, Hashable, Sendable {
    var avatar: String
    var name: String
    var note: String?
    /// SillyTavern's three locks: the default, the open chat, and the open chat's character or group.
    var isDefault = false
    var inChat = false
    var withSubject = false
    var id: String { avatar }
}

/// The user's personas, the one in use, and what the open chat has to do with each.
struct STPersonas: Decodable, Equatable, Sendable {
    /// The avatar file name of the persona in use.
    var current: String?
    var list: [STPersona] = []
    /// This SillyTavern reports its locks, so the app can show and change them.
    var canLock = false
    /// With several personas connected to a chat, SillyTavern asks which one. Otherwise it takes the first.
    var asks = false

    var active: STPersona? { list.first { $0.avatar == current } }

    /// Why the persona in use speaks in the open chat.
    enum Reason: Equatable {
        case chat, subject, byDefault, unlocked
        /// Picked by hand against a lock: SillyTavern goes back the next time the chat opens, to the named
        /// persona or, with several connected ones, to its question.
        case temporary(next: String?)
    }

    /// SillyTavern's order: the chat's persona, then the character's or group's, then the default.
    var reason: Reason? {
        guard canLock, let active else { return nil }
        if active.inChat { return .chat }
        if let locked = list.first(where: \.inChat) { return .temporary(next: locked.name) }
        if active.withSubject { return .subject }
        let connected = list.filter(\.withSubject)
        if !connected.isEmpty { return .temporary(next: connected.count > 1 && asks ? nil : connected[0].name) }
        if active.isDefault { return .byDefault }
        if let usual = list.first(where: \.isDefault) { return .temporary(next: usual.name) }
        return .unlocked
    }
}

enum PersonaLock: String, Sendable {
    case chat, character
    case byDefault = "default"
}

/// SillyTavern's question when several personas are connected to the chat that opens.
struct STPersonaAsk: Decodable, Equatable, Sendable {
    var personas: [String]
    var avatar: String?
    var groupId: String?

    var subject: STSubject? {
        if let groupId { return .group(groupId) }
        if let avatar { return .character(avatar) }
        return nil
    }
}

struct STCharacter: Decodable, Identifiable, Hashable, Sendable {
    /// The avatar file name, SillyTavern's stable key for a character.
    var avatar: String
    var name: String
    var fav: Bool
    var tags: [String]
    var creatorNotes: String?
    var description: String?
    var chat: String?
    var dateLastChat: Double?
    var greetings: Int
    var id: String { avatar }
}

struct STGroup: Decodable, Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var members: [String]
    var fav: Bool
    var chatId: String?
    var chats: [String]
    var dateLastChat: Double?
}

struct STTag: Decodable, Identifiable, Hashable, Sendable {
    var id: String
    var name: String
}

/// A conversation subject: one character or one group.
enum STSubject: Hashable, Sendable {
    case character(String)
    case group(String)

    var isGroup: Bool {
        if case .group = self { return true }
        return false
    }

    var key: String {
        switch self {
        case .character(let avatar): "c:\(avatar)"
        case .group(let id): "g:\(id)"
        }
    }
}

/// One chat of one character or group. Everything that changes a chat names the one it is for, so the
/// page can refuse when it has another one open.
struct STThread: Hashable, Sendable {
    var subject: STSubject
    var chatId: String

    /// The adapter's `thread` argument.
    var arguments: [String: Any] {
        switch subject {
        case .character(let avatar): ["avatar": avatar, "chatId": chatId]
        case .group(let id): ["groupId": id, "chatId": chatId]
        }
    }
}

/// A chat whose messages contain what the user searched for.
struct STChatMatch: Decodable, Identifiable, Hashable, Sendable {
    var fileName: String
    var characterAvatar: String?
    var groupId: String?
    /// The text around the match.
    var passage: String
    var lastDate: Double?

    var id: String { "\(subject?.key ?? ""):\(fileName)" }

    var subject: STSubject? {
        if let groupId { return .group(groupId) }
        if let characterAvatar { return .character(characterAvatar) }
        return nil
    }
}

/// One row of the Chats home: the latest conversation of one character or group.
struct STRecentChat: Decodable, Identifiable, Hashable, Sendable {
    var fileName: String
    var chatName: String
    var characterAvatar: String?
    var groupId: String?
    var lastMessage: String
    var lastSpeaker: String?
    var lastIsUser: Bool
    var lastDate: Double?
    var messageCount: Int

    var id: String { subject?.key ?? fileName }

    var thread: STThread? { subject.map { STThread(subject: $0, chatId: fileName) } }

    var subject: STSubject? {
        if let groupId { return .group(groupId) }
        if let characterAvatar { return .character(characterAvatar) }
        return nil
    }
}

/// One chat file of a character or group.
struct STChatFile: Decodable, Identifiable, Hashable, Sendable {
    var fileName: String
    var messageCount: Int
    var lastMessage: String
    var lastDate: Double?
    var isBranch: Bool
    var id: String { fileName }
}

/// A file in SillyTavern's send form.
struct STAttachment: Decodable, Equatable, Sendable {
    var name: String
    var size: Int
}

/// The expression sprite a character shows, as SillyTavern's Character Expressions chose it.
/// `name` is the character's name, the key SillyTavern itself uses for expressions.
struct STExpression: Decodable, Equatable, Sendable {
    var name: String
    var expression: String
    /// A server path, such as /characters/Mirelle Vance/joy.png.
    var imageSrc: String
}

/// A character's expression sprites on the server, and whether SillyTavern's Character Expressions is on to show them.
struct STSprites: Decodable, Equatable, Sendable {
    var count: Int
    var enabled: Bool
}

/// A file picked in the app, on its way into SillyTavern's send form.
struct PickedFile: Sendable {
    var name: String
    var type: String
    var data: Data
}

/// What the conversation chrome needs to know about the open chat.
struct STChatState: Decodable, Equatable, Sendable {
    var chatId: String?
    var characterAvatar: String?
    var groupId: String?
    var name: String?
    var generating: Bool
    var messageCount: Int
    var last: STLastMessage?
    var groupMembers: [String]
    /// Files waiting in SillyTavern's send form; they go out with the next message.
    var attachments: [STAttachment]
    /// The expression sprite each character shows in this chat, for those that have one.
    var expressions: [STExpression]
    /// The chat ends with the user's message, or with a reply that stopped before its first word.
    var replyMissing: Bool
    /// The last reply failed. The page says why at the end of the chat and offers another try.
    var replyFailed: Bool

    static let none = STChatState(chatId: nil, characterAvatar: nil, groupId: nil, name: nil, generating: false, messageCount: 0, last: nil, groupMembers: [], attachments: [], expressions: [], replyMissing: false, replyFailed: false)

    func expression(of name: String?) -> STExpression? {
        guard let name else { return nil }
        return expressions.first { $0.name == name }
    }

    var subject: STSubject? {
        if let groupId { return .group(groupId) }
        if let characterAvatar { return .character(characterAvatar) }
        return nil
    }

    var thread: STThread? {
        guard let subject, let chatId else { return nil }
        return STThread(subject: subject, chatId: chatId)
    }
}

struct STLastMessage: Decodable, Equatable, Sendable {
    var index: Int
    var isUser: Bool
    var swipeId: Int
    var swipeCount: Int
    /// The chat's opening message, where swipes choose a greeting instead of generating.
    var isGreeting: Bool
}

struct STQuickReplySet: Decodable, Identifiable, Hashable, Sendable {
    var name: String
    var scope: String
    var replies: [STQuickReply]
    var id: String { "\(scope):\(name)" }
}

struct STQuickReply: Decodable, Identifiable, Hashable, Sendable {
    var setName: String
    var id: Int
    var label: String
    var title: String?
    var icon: String?
    var pinned: Bool
    /// A reply whose context menu opens further sets, shown as a drill-in list.
    var children: [STQuickReplySet]?
    /// Reply ids are only unique within their set.
    var key: String { "\(setName)#\(id)" }
}

struct STCommand: Decodable, Identifiable, Hashable, Sendable {
    var name: String
    var aliases: [String]
    var help: String
    var id: String { name }
}

struct STMacro: Decodable, Identifiable, Hashable, Sendable {
    var name: String
    var help: String
    var id: String { name }
}

struct STAIConfig: Decodable, Equatable, Sendable {
    var profiles: [STConnectionProfile]
    var selectedProfile: String?
    var presets: [String]
    var selectedPreset: String?
    /// SillyTavern's reasoning effort value, or nil when the current API has none.
    var reasoningEffort: String?
    var reasoningOptions: [String]
    var temperature: Double?
}

struct STConnectionProfile: Decodable, Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var detail: String?
}

/// A long-press on a message in the transcript.
struct STMessageMenuRequest: Decodable, Equatable, Sendable {
    /// The adapter's number for this message. It stays with the message when others are deleted.
    var ref: Int
    var isUser: Bool
    var isSystem: Bool
    var isHidden: Bool
    var text: String
    /// The text without its HTML.
    var preview: String
}

/// Events the adapter posts. `type` selects the payload.
struct STBridgeEvent: Decodable, Sendable {
    var type: String
}

struct STBridgeEnvelope<Payload: Decodable & Sendable>: Decodable, Sendable {
    var type: String
    var payload: Payload
}
