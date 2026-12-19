import Foundation
import Observation

/// Chats that got a message while the user wasn't looking at them, for the dot in the chat list.
///
/// The app remembers them itself. SillyTavern doesn't record what was read, and what another device showed is
/// unknown here, so only messages that arrive on this device count.
@MainActor
@Observable
final class UnreadReplies {
    static let shared = UnreadReplies()

    /// Where the new part begins in each chat that has one, by server, character or group, and chat.
    private var chats: [String: [String: [String: Int]]]
    @ObservationIgnored private let defaults: UserDefaults
    private static let unknown = -1
    private static let key = "unread.v2"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        chats = defaults.dictionary(forKey: Self.key) as? [String: [String: [String: Int]]] ?? [:]
    }

    func contains(_ thread: STThread, on server: UUID) -> Bool {
        chats[server.uuidString]?[thread.subject.key]?[thread.chatId] != nil
    }

    /// The index the new messages begin at, if the app knows it. The user's own message may come first.
    func beginning(of thread: STThread, on server: UUID) -> Int? {
        chats[server.uuidString]?[thread.subject.key]?[thread.chatId].flatMap { $0 == Self.unknown ? nil : $0 }
    }

    /// Whether any chat with them has a new message.
    func contains(_ subject: STSubject, on server: UUID) -> Bool {
        chats[server.uuidString]?[subject.key] != nil
    }

    /// Further messages don't move the beginning.
    func mark(_ thread: STThread, from index: Int?, on server: UUID) {
        guard !contains(thread, on: server) else { return }
        chats[server.uuidString, default: [:]][thread.subject.key, default: [:]][thread.chatId] = index ?? Self.unknown
        save()
    }

    func clear(_ thread: STThread, on server: UUID) {
        guard contains(thread, on: server) else { return }
        filter(thread.subject, on: server) { $0 != thread.chatId }
    }

    /// Forgets the chats that are not among these any more.
    func keep(only chatIds: [String], of subject: STSubject, on server: UUID) {
        guard contains(subject, on: server) else { return }
        filter(subject, on: server, chatIds.contains)
    }

    private func filter(_ subject: STSubject, on server: UUID, _ isKept: (String) -> Bool) {
        let kept = (chats[server.uuidString]?[subject.key] ?? [:]).filter { isKept($0.key) }
        chats[server.uuidString]?[subject.key] = kept.isEmpty ? nil : kept
        save()
    }

    func forget(_ server: UUID) {
        guard chats.removeValue(forKey: server.uuidString) != nil else { return }
        save()
    }

    private func save() { defaults.set(chats, forKey: Self.key) }
}

extension STChatState {
    /// Where the messages begin that came since `earlier`, if the last one isn't the user's: a reply, another swipe
    /// or a picture. What the user wrote before it counts too.
    func newMessages(since earlier: STChatState) -> Int? {
        guard thread != nil, thread == earlier.thread, let last, !last.isUser, !last.isGreeting else { return nil }
        guard let before = earlier.last else { return 0 }
        if last.index > before.index { return before.index + 1 }
        return last.index == before.index && last.swipeCount > before.swipeCount ? last.index : nil
    }
}
