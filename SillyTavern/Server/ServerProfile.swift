import Foundation

/// One SillyTavern server the user has added. The app stores only its address and a display name;
/// the session itself lives in that server's own website data store.
struct ServerProfile: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var name: String
    var url: URL

    init(id: UUID = UUID(), name: String? = nil, url: URL) {
        self.id = id
        self.url = url
        self.name = name ?? url.host() ?? url.absoluteString
    }
}

enum ServerAddressError: Error, Equatable {
    case empty
    case unsupportedScheme
    case invalid
}

enum ServerAddress {
    /// Turns what a person types ("192.168.0.24:8000", "tavern.example.net/") into the server's base URL.
    /// Plain addresses default to http, which is how most self-hosted SillyTavern servers run.
    static func normalize(_ input: String) throws(ServerAddressError) -> URL {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw .empty }
        let withScheme = trimmed.contains("://") ? trimmed : "http://\(trimmed)"
        guard var components = URLComponents(string: withScheme) else { throw .invalid }
        guard let scheme = components.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            throw .unsupportedScheme
        }
        guard let host = components.host, !host.isEmpty else { throw .invalid }
        components.scheme = scheme
        components.host = host.lowercased()
        components.query = nil
        components.fragment = nil
        var path = components.path
        while path.hasSuffix("/") { path.removeLast() }
        components.path = path
        guard let url = components.url else { throw .invalid }
        return url
    }

    /// Whether two URLs share scheme, host and port: the origin the bridge trusts.
    static func sameOrigin(_ lhs: URL, _ rhs: URL) -> Bool {
        lhs.scheme?.lowercased() == rhs.scheme?.lowercased()
            && lhs.host()?.lowercased() == rhs.host()?.lowercased()
            && effectivePort(lhs) == effectivePort(rhs)
    }

    static func effectivePort(_ url: URL) -> Int? {
        if let port = url.port { return port }
        switch url.scheme?.lowercased() {
        case "http": return 80
        case "https": return 443
        default: return nil
        }
    }
}
