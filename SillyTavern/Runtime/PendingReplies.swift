import Foundation

/// A chat reply, or a picture for a chat, that the page waits for. The server finishes it without the page (SillyTavern's getPendingReplies).
struct STPendingReply: Decodable, Equatable, Identifiable, Sendable {
    var id: String
    var chatId: String
    var groupId: String?
    /// The character that replies.
    var avatar: String?
    /// What it is, such as `reply`, `swipe` or `image`.
    var kind: String?
    /// Its place in the chat, if it is known before it is there.
    var message: Int?
}

/// The replies the page waits for, and the headers its own requests to the server carry.
struct STPendingReplies: Decodable, Equatable, Sendable {
    var replies: [STPendingReply] = []
    var headers: [String: String] = [:]
}

/// What the app has to know about a reply once it is there. iOS keeps it with the waiting request,
/// as the app may have been ended meanwhile.
struct ReplyTicket: Codable, Equatable, Sendable {
    var replyId: String
    var server: UUID
    var chatId: String
    var groupId: String?
    var avatar: String?
    /// Who replies, and the group's name in a group chat.
    var speaker: String
    var group: String?
    /// A picture instead of a reply.
    var isPicture = false
    /// Where in the chat the notification leads. Nil for the end.
    var message: Int?
    /// What the user wants to hear about.
    var announcesReply = true
    var announcesFailure = true

    var subject: STSubject? {
        if let groupId { return .group(groupId) }
        if let avatar { return .character(avatar) }
        return nil
    }

    var thread: STThread? { subject.map { STThread(subject: $0, chatId: chatId) } }

    var encoded: String? {
        (try? JSONEncoder().encode(self)).flatMap { String(data: $0, encoding: .utf8) }
    }

    init?(encoded: String?) {
        guard let encoded, let ticket = try? JSONDecoder().decode(Self.self, from: Data(encoded.utf8)) else { return nil }
        self = ticket
    }

    init(_ reply: STPendingReply, server: UUID, speaker: String, group: String?) {
        replyId = reply.id
        self.server = server
        chatId = reply.chatId
        groupId = reply.groupId
        avatar = reply.avatar
        isPicture = reply.kind == "image"
        message = reply.message
        self.speaker = speaker
        self.group = group
    }
}

/// A request that the server answers once a reply is finished, or at once if it already is.
struct ReplyRequest: Sendable {
    /// Names the answers that the server keeps for a page that is away.
    static let answerHeader = "X-Resumable-Request"

    var ticket: ReplyTicket
    var request: URLRequest
    /// The page's sign-in with the server. Not a header of the request: iOS would hand that on to wherever
    /// the server redirects, and it follows redirects of background downloads without asking.
    var cookies: [HTTPCookie]

    init(ticket: ReplyTicket, server: URL, headers: [String: String], cookies: [HTTPCookie]) {
        self.ticket = ticket
        let url = server.appending(path: "api/resumable/attach")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        for (name, value) in headers where name.lowercased() != "cookie" { request.setValue(value, forHTTPHeaderField: name) }
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["id": ticket.replyId, "offset": 0])
        self.request = request
        self.cookies = cookies.filter { $0.belongs(to: url) }
    }
}

enum ReplyOutcome: Equatable, Sendable {
    case ready, failed

    /// Reads the server's answer as the page does. Nil if it doesn't settle how the reply ended, such as when the page
    /// already has it or the answer can't be read. Then the app says nothing, and the chat shows it.
    init?(status: Int, isReply: Bool, body: Data?) {
        guard isReply else { return nil }
        if status >= 400 { self = .failed; return }
        guard let body, !body.isEmpty else { return nil }
        self = .ready
        // SillyTavern reports many failures of the AI service as an ordinary answer with an error in it, or as an error
        // in the middle of a stream.
        for message in body.first == UInt8(ascii: "{") ? [body] : Self.events(in: body) {
            guard let answer = (try? JSONSerialization.jsonObject(with: message)) as? [String: Any] else { continue }
            if Self.says(answer["error"]) { self = .failed; return }
            // An error for a text completion, and a mere note for a chat completion.
            if answer["message"] is String || answer["detail"] is String { return nil }
        }
    }

    /// The messages of an event stream that could be about an error, up to its end mark.
    private static func events(in stream: Data) -> [Data] {
        var events: [Data] = []
        for line in stream.split(whereSeparator: { $0 == UInt8(ascii: "\n") || $0 == UInt8(ascii: "\r") }) where line.starts(with: Data("data:".utf8)) {
            let message = line.dropFirst(5).drop { $0 == UInt8(ascii: " ") }
            if message.elementsEqual(Data("[DONE]".utf8)) { break }
            if ["\"error\"", "\"message\"", "\"detail\""].contains(where: { message.range(of: Data($0.utf8)) != nil }) { events.append(Data(message)) }
        }
        return events
    }

    /// Whether JavaScript would take the value for a yes.
    private static func says(_ value: Any?) -> Bool {
        switch value {
        case nil, is NSNull: false
        case let text as String: !text.isEmpty
        case let number as NSNumber: number.boolValue
        default: true
        }
    }
}

extension HTTPCookie {
    /// The rules a browser applies before it sends a cookie.
    func belongs(to url: URL) -> Bool {
        guard let host = url.host()?.lowercased() else { return false }
        if isSecure && url.scheme != "https" { return false }
        if let expiresDate, expiresDate < .now { return false }
        let domain = self.domain.lowercased()
        let name = domain.hasPrefix(".") ? String(domain.dropFirst()) : domain
        guard host == name || (domain.hasPrefix(".") && host.hasSuffix(domain)) else { return false }
        let path = self.path, target = url.path()
        return target == path || target.hasPrefix(path.hasSuffix("/") ? path : path + "/")
    }
}
