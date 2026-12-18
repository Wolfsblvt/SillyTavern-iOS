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
    /// A user name or password inside the address. It would be saved and shown with the address, so the
    /// app asks for them when it connects instead.
    case containsCredentials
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
        guard components.user == nil, components.password == nil else { throw .containsCredentials }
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

    static func withoutCredentials(_ url: URL) -> URL {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.user != nil || components.password != nil else { return url }
        components.user = nil
        components.password = nil
        return components.url ?? url
    }

    /// Whether two URLs share scheme, host and port: the origin the bridge trusts.
    static func sameOrigin(_ lhs: URL, _ rhs: URL) -> Bool {
        ServerOrigin(lhs) == ServerOrigin(rhs)
    }
}

/// Scheme, host and port: what a page, a cookie jar or saved credentials belong to.
struct ServerOrigin: Equatable, Sendable {
    let scheme: String
    let host: String
    let port: Int?

    /// A port of 0 is how WebKit and URLSession report a scheme's default port.
    init(scheme: String, host: String, port: Int?) {
        let scheme = scheme.lowercased()
        self.scheme = scheme
        // Some APIs write an IPv6 host in brackets and some don't.
        self.host = host.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        if let port, port != 0 {
            self.port = port
        } else {
            self.port = ["http": 80, "https": 443][scheme]
        }
    }

    init(_ url: URL) {
        self.init(scheme: url.scheme ?? "", host: url.host() ?? "", port: url.port)
    }

    /// A server that asks for credentials. A proxy on the way is never this server.
    init?(_ space: URLProtectionSpace) {
        guard !space.isProxy(), let scheme = space.protocol else { return nil }
        self.init(scheme: scheme, host: space.host, port: space.port)
    }

    /// The origin as a page's `location.origin` spells it.
    var serialized: String {
        let name = host.contains(":") ? "[\(host)]" : host
        let standard = ["http": 80, "https": 443][scheme]
        guard let port, port != standard else { return "\(scheme)://\(name)" }
        return "\(scheme)://\(name):\(port)"
    }
}
