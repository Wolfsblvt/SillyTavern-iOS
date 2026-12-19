import Foundation
import WebKit

enum STBridgeError: Error, LocalizedError {
    case notReady
    case badResponse
    case page(String)

    var errorDescription: String? {
        switch self {
        case .notReady: "SillyTavern isn't ready yet."
        case .badResponse: "SillyTavern sent an answer the app couldn't read."
        case .page(let message): message
        }
    }
}

/// Typed calls into the companion adapter running in the SillyTavern page.
///
/// Every call goes through `window.STCompanion.call(method, args)`, which returns
/// `{ ok: true, value }` or `{ ok: false, error }` as a JSON string.
///
/// A call carries the user's words, so it only goes to the SillyTavern page that reported itself ready.
/// The runtime hands out that page's origin, or nil while another page loads or shows, and the script
/// checks it again in the page before the arguments reach any page code: a redirect can land in between.
@MainActor
struct STBridge {
    let webView: WKWebView
    let origin: String?

    private struct Reply<Value: Decodable>: Decodable {
        var ok: Bool
        var value: Value?
        var error: String?
    }

    private struct Nothing: Decodable {}

    private static let notReady = "__not_ready__"

    func call<Value: Decodable>(_ method: String, _ args: [String: Any] = [:], as type: Value.Type = Value.self) async throws -> Value {
        guard let value = try await reply(to: method, args, as: type) else { throw STBridgeError.badResponse }
        return value
    }

    /// A call whose result the app doesn't need.
    func run(_ method: String, _ args: [String: Any] = [:]) async throws {
        _ = try await reply(to: method, args, as: Nothing.self)
    }

    private func reply<Value: Decodable>(to method: String, _ args: [String: Any], as type: Value.Type) async throws -> Value? {
        guard let origin else { throw STBridgeError.notReady }
        // `location` can't be replaced by a page's own scripts.
        let script = """
        if (location.origin !== origin || !window.STCompanion) { return '{"ok":false,"error":"\(Self.notReady)"}'; }
        return await window.STCompanion.call(method, args);
        """
        let raw = try await webView.callAsyncJavaScript(
            script, arguments: ["origin": origin, "method": method, "args": args], in: nil, contentWorld: .page
        )
        guard let json = raw as? String, let data = json.data(using: .utf8) else { throw STBridgeError.badResponse }
        let reply = try JSONDecoder().decode(Reply<Value>.self, from: data)
        guard reply.ok else {
            if reply.error == Self.notReady { throw STBridgeError.notReady }
            throw STBridgeError.page(reply.error ?? "SillyTavern reported an error.")
        }
        return reply.value
    }
}
