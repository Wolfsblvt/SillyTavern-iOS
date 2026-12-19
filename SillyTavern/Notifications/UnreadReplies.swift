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

    /// The chat with the new message, by server and then by character or group.
    private var chats: [String: [String: String]]
    @ObservationIgnored private let defaults: UserDefaults
    private static let key = "unread.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        chats = defaults.dictionary(forKey: Self.key) as? [String: [String: String]] ?? [:]
    }

    func contains(_ thread: STThread, on server: UUID) -> Bool {
        chats[server.uuidString]?[thread.subject.key] == thread.chatId
    }

    func mark(_ thread: STThread, on server: UUID) {
        guard !contains(thread, on: server) else { return }
        chats[server.uuidString, default: [:]][thread.subject.key] = thread.chatId
        save()
    }

    func clear(_ thread: STThread, on server: UUID) {
        guard contains(thread, on: server) else { return }
        chats[server.uuidString]?[thread.subject.key] = nil
        save()
    }

    func forget(_ server: UUID) {
        guard chats.removeValue(forKey: server.uuidString) != nil else { return }
        save()
    }

    private func save() { defaults.set(chats, forKey: Self.key) }
}

extension STChatState {
    /// The chat got a message the user didn't write since `earlier`: a reply, another swipe or a picture.
    func hasNewMessage(since earlier: STChatState) -> Bool {
        guard thread != nil, thread == earlier.thread, let last, !last.isUser, !last.isGreeting else { return false }
        guard let before = earlier.last else { return true }
        return last.index > before.index || (last.index == before.index && last.swipeCount > before.swipeCount)
    }
}
