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
@MainActor
struct STBridge {
    let webView: WKWebView

    private struct Reply<Value: Decodable>: Decodable {
        var ok: Bool
        var value: Value?
        var error: String?
    }

    private struct Nothing: Decodable {}

    func call<Value: Decodable>(_ method: String, _ args: [String: Any] = [:], as type: Value.Type = Value.self) async throws -> Value {
        let script = """
        if (!window.STCompanion) { return JSON.stringify({ ok: false, error: '__not_ready__' }); }
        return await window.STCompanion.call(method, args);
        """
        let raw = try await webView.callAsyncJavaScript(script, arguments: ["method": method, "args": args], in: nil, contentWorld: .page)
        guard let json = raw as? String, let data = json.data(using: .utf8) else { throw STBridgeError.badResponse }
        let reply = try JSONDecoder().decode(Reply<Value>.self, from: data)
        guard reply.ok else {
            if reply.error == "__not_ready__" { throw STBridgeError.notReady }
            throw STBridgeError.page(reply.error ?? "SillyTavern reported an error.")
        }
        guard let value = reply.value else { throw STBridgeError.badResponse }
        return value
    }

    /// A call whose result the app doesn't need.
    func run(_ method: String, _ args: [String: Any] = [:]) async throws {
        let script = """
        if (!window.STCompanion) { return JSON.stringify({ ok: false, error: '__not_ready__' }); }
        return await window.STCompanion.call(method, args);
        """
        let raw = try await webView.callAsyncJavaScript(script, arguments: ["method": method, "args": args], in: nil, contentWorld: .page)
        guard let json = raw as? String, let data = json.data(using: .utf8) else { throw STBridgeError.badResponse }
        let reply = try JSONDecoder().decode(Reply<Nothing>.self, from: data)
        guard reply.ok else {
            if reply.error == "__not_ready__" { throw STBridgeError.notReady }
            throw STBridgeError.page(reply.error ?? "SillyTavern reported an error.")
        }
    }
}
