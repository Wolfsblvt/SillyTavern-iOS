import Foundation
import Network
import Testing
@testable import SillyTavern

/// Waiting for a reply through iOS, and what the app says once it is there.
@Suite(.serialized)
@MainActor
struct ReplyNotificationTests {
    private let server = URL(string: "http://192.0.2.7:8000/tavern")!

    private func pending(_ json: String) throws -> STPendingReplies {
        try JSONDecoder().decode(STPendingReplies.self, from: Data(json.utf8))
    }

    private func ticket(group: Bool = false) throws -> ReplyTicket {
        let json = #"{"replies":[{"id":"reply-1","chatId":"Tomo - 1","groupId":\#(group ? #""7""# : "null"),"avatar":"Tomo.png","kind":"reply","date":1}],"headers":{"X-CSRF-Token":"abc"}}"#
        let reply = try #require(try pending(json).replies.first)
        return ReplyTicket(reply, server: UUID(), speaker: "Tomo", group: group ? "Late Night Crew" : nil)
    }

    private func cookie(_ name: String, domain: String, path: String = "/", secure: Bool = false) throws -> HTTPCookie {
        var properties: [HTTPCookiePropertyKey: Any] = [.name: name, .value: "1", .domain: domain, .path: path]
        if secure { properties[.secure] = "TRUE" }
        return try #require(HTTPCookie(properties: properties))
    }

    @Test func asksTheServerForTheWholeReply() throws {
        let item = try ReplyRequest(ticket: ticket(), server: server, headers: ["X-CSRF-Token": "abc", "cookie": "page=1"], cookies: [
            cookie("session", domain: "192.0.2.7"),
            cookie("elsewhere", domain: "192.0.2.8"),
            cookie("secure", domain: "192.0.2.7", secure: true),
            cookie("otherPath", domain: "192.0.2.7", path: "/tav"),
        ])
        #expect(item.request.url?.absoluteString == "http://192.0.2.7:8000/tavern/api/resumable/attach")
        #expect(item.request.httpMethod == "POST")
        #expect(item.request.value(forHTTPHeaderField: "X-CSRF-Token") == "abc")
        #expect(item.cookies.map(\.name) == ["session"])
        // As a header, iOS would pass them on to wherever the server redirects.
        #expect(item.request.value(forHTTPHeaderField: "Cookie") == nil)
        let sent = try #require(item.request.httpBody)
        let body = try #require(try JSONSerialization.jsonObject(with: sent) as? [String: Any])
        #expect(body["id"] as? String == "reply-1")
        #expect(body["offset"] as? Int == 0)
    }

    @Test func tellsARepliesEndFromAnAnswerAboutSomethingElse() {
        func outcome(_ status: Int, isReply: Bool = true, _ body: String) -> ReplyOutcome? {
            ReplyOutcome(status: status, isReply: isReply, body: Data(body.utf8))
        }
        #expect(outcome(200, "data: {\"choices\":[]}\n\ndata: [DONE]\n\n") == .ready)
        #expect(outcome(200, #"{"choices":[{"message":{"content":"Hi"}}]}"#) == .ready)
        #expect(outcome(200, #"{"choices":[],"error":false}"#) == .ready)
        #expect(outcome(200, #"{"error":true}"#) == .failed)
        #expect(outcome(200, #"{"error":{"message":"No credits"}}"#) == .failed)
        #expect(outcome(502, "Bad Gateway") == .failed)
        // An error in the middle of a stream ends the reply, as in the page.
        #expect(outcome(200, """
        data: {"type":"message_start","message":{"id":"not an error"}}

        data: {"choices":[{"delta":{"content":"The lamp went"}}]}

        data: {"error":{"message":"Provider disconnected."}}


        """) == .failed)
        #expect(outcome(200, "data: {\"choices\":[{\"delta\":{\"content\":\"an \\\"error\\\"\"}}],\"error\":null}\r\n\r\ndata: [DONE]\r\n\r\n") == .ready)
        // Nobody can tell how these ended.
        #expect(outcome(200, "data: {\"detail\":\"Model not loaded\"}\n\n") == nil)
        #expect(outcome(200, "") == nil)
        #expect(ReplyOutcome(status: 200, isReply: true, body: nil) == nil)
        #expect(ReplyOutcome(status: 500, isReply: true, body: nil) == .failed)
        // The page has the reply already, or the session is over.
        #expect(outcome(404, isReply: false, "Not Found") == nil)
        #expect(outcome(403, isReply: false, "Forbidden") == nil)
    }

    @Test func saysWhoRepliedButNotWhat() throws {
        let ticket = try ticket(group: true)
        let content = try #require(ReplyNotifications.content(for: ticket, .ready))
        #expect(content.title == "Tomo")
        #expect(content.subtitle == "Late Night Crew")
        #expect(content.body == "The reply is ready.")
        let opened = try #require(ReplyNotifications.ticket(in: content))
        #expect(opened == ticket)
        #expect(opened.subject == .group("7"))
        #expect(opened.chatId == "Tomo - 1")
    }

    @Test func leadsToTheMessageUnlessItFailed() throws {
        let reply = try #require(try pending(#"{"replies":[{"id":"reply-1","chatId":"Tomo - 1","groupId":null,"avatar":"Tomo.png","kind":"reply","message":12}],"headers":{}}"#).replies.first)
        let ticket = ReplyTicket(reply, server: UUID(), speaker: "Tomo", group: nil)
        let ready = try #require(ReplyNotifications.content(for: ticket, .ready))
        #expect(ReplyNotifications.ticket(in: ready)?.message == 12)
        let failed = try #require(ReplyNotifications.content(for: ticket, .failed))
        #expect(ReplyNotifications.ticket(in: failed)?.message == nil)
    }

    @Test func tellsPicturesFromReplies() throws {
        let json = #"{"replies":[{"id":"image-1","chatId":"Tomo - 1","groupId":null,"avatar":"Tomo.png","kind":"image","date":1}]}"#
        let replies = try JSONDecoder().decode([String: [STPendingReply]].self, from: Data(json.utf8))["replies"]
        let picture = try #require(replies?.first)
        let ticket = ReplyTicket(picture, server: UUID(), speaker: "Tomo", group: nil)
        #expect(ReplyNotifications.content(for: ticket, .ready)?.body == "The picture is ready.")
        #expect(ReplyNotifications.content(for: ticket, .failed)?.body == "The picture couldn’t be generated.")
        #expect(ReplyTicket(encoded: ticket.encoded) == ticket)
    }

    @Test func marksTheChatWithTheNewMessageUntilItIsSeen() throws {
        let defaults = try #require(UserDefaults(suiteName: "UnreadRepliesTests-\(UUID().uuidString)"))
        let unread = UnreadReplies(defaults: defaults)
        let home = UUID(), other = UUID()
        let thread = try #require(try ticket().thread)
        let older = STThread(subject: thread.subject, chatId: "Tomo - 0")
        unread.mark(thread, from: 12, on: home)
        unread.clear(older, on: home)
        // The app may be ended before the user comes back.
        let reloaded = UnreadReplies(defaults: defaults)
        #expect(reloaded.contains(thread, on: home))
        #expect(reloaded.beginning(of: thread, on: home) == 12)
        #expect(!reloaded.contains(older, on: home))
        #expect(!reloaded.contains(thread, on: other))
        reloaded.clear(thread, on: home)
        #expect(!UnreadReplies(defaults: defaults).contains(thread, on: home))
    }

    @Test func marksEveryChatOnItsOwn() throws {
        let defaults = try #require(UserDefaults(suiteName: "UnreadRepliesTests-\(UUID().uuidString)"))
        let unread = UnreadReplies(defaults: defaults)
        let home = UUID(), tomo = STSubject.character("Tomo.png")
        let first = STThread(subject: tomo, chatId: "Tomo - 1"), second = STThread(subject: tomo, chatId: "Tomo - 2")
        unread.mark(first, from: nil, on: home)
        unread.mark(second, from: 3, on: home)
        unread.mark(second, from: 5, on: home)
        // It begins with the first new message, and a picture doesn't say where it went.
        #expect(unread.beginning(of: second, on: home) == 3)
        #expect(unread.beginning(of: first, on: home) == nil)
        unread.clear(second, on: home)
        #expect(unread.contains(first, on: home))
        #expect(!unread.contains(second, on: home))
        #expect(UnreadReplies(defaults: defaults).contains(tomo, on: home))
        #expect(!unread.contains(.group("Tomo.png"), on: home))
        // A chat that was deleted or renamed elsewhere.
        unread.keep(only: ["Tomo - 1", "Tomo - 2"], of: tomo, on: home)
        #expect(unread.contains(tomo, on: home))
        unread.keep(only: ["Tomo - 2"], of: tomo, on: home)
        #expect(!unread.contains(tomo, on: home))
    }

    @Test func staysQuietAfterSigningOut() throws {
        let waiter = ReplyWaiter(identifier: "ReplyNotificationTests-\(UUID().uuidString)")
        var ends: [ReplyOutcome] = [], answers = 0
        waiter.onEnd = { _, outcome in ends.append(outcome) }
        waiter.onAnswer = { answers += 1 }
        let ticket = try ticket()
        waiter.finish(ticket, isReply: true, .ready)
        // The page has to look for itself how this one ended.
        waiter.finish(ticket, isReply: true, nil)
        waiter.finish(ticket, isReply: false, nil)
        #expect(ends == [.ready])
        #expect(answers == 2)
        waiter.dismiss(ticket.server)
        waiter.finish(ticket, isReply: true, .ready)
        #expect(ends == [.ready])
    }

    @Test(.timeLimit(.minutes(2))) func keepsTheSignInFromAnotherHost() async throws {
        // Two servers on one machine, the second reached by another name.
        let elsewhere = try await TestServer { _ in "HTTP/1.1 200 OK\r\n\(ReplyRequest.answerHeader): reply-1\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok" }
        let target = "http://localhost:\(elsewhere.port)/"
        let home = try await TestServer { _ in "HTTP/1.1 307 Temporary Redirect\r\nLocation: \(target)\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" }
        let waiter = ReplyWaiter(identifier: "ReplyNotificationTests-\(UUID().uuidString)")
        let request = try ReplyRequest(ticket: ticket(), server: #require(URL(string: "http://127.0.0.1:\(home.port)")), headers: ["X-CSRF-Token": "abc"], cookies: [
            cookie("session", domain: "127.0.0.1"),
        ])
        await withCheckedContinuation { (answered: CheckedContinuation<Void, Never>) in
            waiter.onAnswer = { waiter.onAnswer = nil; answered.resume() }
            waiter.wait(for: [request])
        }
        let first = try #require(home.requests.first), second = try #require(elsewhere.requests.first)
        #expect(first.lowercased().contains("cookie: session=1"))
        #expect(!second.lowercased().contains("cookie:"))
        waiter.stop()
        #expect(HTTPCookieStorage.shared.cookies?.isEmpty != false)
    }

    @Test func tellsNewMessagesFromTheUsersOwnChanges() {
        func chat(_ index: Int, isUser: Bool = false, swipes: Int = 1, greeting: Bool = false, chatId: String = "Tomo - 1") -> STChatState {
            var state = STChatState.none
            state.characterAvatar = "Tomo.png"
            state.chatId = chatId
            state.last = STLastMessage(index: index, isUser: isUser, swipeId: swipes - 1, swipeCount: swipes, isGreeting: greeting)
            return state
        }
        #expect(chat(4).newMessages(since: chat(2)) == 3)
        #expect(chat(1).newMessages(since: chat(0, greeting: true)) == 1)
        #expect(chat(4, swipes: 2).newMessages(since: chat(4)) == 4)
        // The user's own message without a reply, a swipe back, a deletion, and another chat.
        #expect(chat(5, isUser: true).newMessages(since: chat(4)) == nil)
        #expect(chat(4).newMessages(since: chat(4)) == nil)
        #expect(chat(2).newMessages(since: chat(4)) == nil)
        #expect(chat(9).newMessages(since: chat(2, chatId: "Tomo - 2")) == nil)
        #expect(chat(0, greeting: true).newMessages(since: .none) == nil)
    }

    @Test func staysQuietAboutWhatTheUserTurnedOff() throws {
        var ticket = try ticket()
        ticket.announcesFailure = false
        #expect(ReplyNotifications.content(for: ticket, .failed) == nil)
        #expect(ReplyNotifications.content(for: ticket, .ready) != nil)
        #expect(ticket.subject == .character("Tomo.png"))
    }
}

/// Answers every request the same way and keeps what it was asked.
private final class TestServer: @unchecked Sendable {
    private let listener: NWListener
    private let answer: @Sendable (String) -> String
    private let lock = NSLock()
    private var received: [String] = []

    var port: UInt16 { listener.port?.rawValue ?? 0 }
    var requests: [String] { lock.withLock { received } }

    init(answer: @escaping @Sendable (String) -> String) async throws {
        self.answer = answer
        listener = try NWListener(using: .tcp, on: .any)
        listener.newConnectionHandler = { [weak self] connection in
            connection.start(queue: .global())
            self?.read(connection, "")
        }
        let listener = listener
        await withCheckedContinuation { (ready: CheckedContinuation<Void, Never>) in
            listener.stateUpdateHandler = { state in
                guard case .ready = state else { return }
                listener.stateUpdateHandler = nil
                ready.resume()
            }
            listener.start(queue: .global())
        }
    }

    deinit { listener.cancel() }

    private func read(_ connection: NWConnection, _ before: String) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, ended, error in
            let text = before + String(decoding: data ?? Data(), as: UTF8.self)
            let parts = text.components(separatedBy: "\r\n\r\n")
            let length = parts[0].components(separatedBy: "\r\n").first { $0.lowercased().hasPrefix("content-length:") }
                .flatMap { Int($0.split(separator: ":")[1].trimmingCharacters(in: .whitespaces)) } ?? 0
            guard parts.count > 1, parts[1].utf8.count >= length else {
                if !ended && error == nil { self.read(connection, text) }
                return
            }
            self.lock.withLock { self.received.append(text) }
            connection.send(content: Data(self.answer(text).utf8), completion: .contentProcessed { _ in connection.cancel() })
        }
    }
}
