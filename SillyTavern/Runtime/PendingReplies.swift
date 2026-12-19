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

    init(ticket: ReplyTicket, server: URL, headers: [String: String], cookies: [HTTPCookie]) {
        self.ticket = ticket
        let url = server.appending(path: "api/resumable/attach")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        for (name, value) in headers { request.setValue(value, forHTTPHeaderField: name) }
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // The cookies go with this one request. The system's shared cookie jar would mix servers on one host.
        request.httpShouldHandleCookies = false
        for (name, value) in HTTPCookie.requestHeaderFields(with: cookies.filter { $0.belongs(to: url) }) {
            request.setValue(value, forHTTPHeaderField: name)
        }
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["id": ticket.replyId, "offset": 0])
        self.request = request
    }
}

enum ReplyOutcome: Equatable, Sendable {
    case ready, failed

    /// Reads the server's answer. Nil if it says nothing about the reply, such as when the page already has it.
    init?(status: Int, isReply: Bool, body: Data) {
        guard isReply else { return nil }
        // SillyTavern reports many failures of the AI service as an ordinary answer with an error in it.
        self = status >= 400 || Self.hasError(body) ? .failed : .ready
    }

    private static func hasError(_ body: Data) -> Bool {
        guard body.first == UInt8(ascii: "{"),
              let answer = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any],
              let error = answer["error"], !(error is NSNull) else { return false }
        return (error as? Bool) ?? true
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
