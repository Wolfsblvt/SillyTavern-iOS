import Foundation
import Security

/// HTTP basic-auth credentials for one server, and the realm they were entered for.
struct BasicAuthCredential: Codable, Equatable, Sendable {
    var user: String
    var password: String
    var realm: String?

    /// Whether these answer a challenge: the same scheme, host, port and realm they were entered for.
    /// Another service on the same machine, or the same server over plain HTTP, asks for its own.
    func answers(_ space: URLProtectionSpace, of server: URL) -> Bool {
        ServerOrigin(space) == ServerOrigin(server) && space.realm == realm
    }
}

/// Keeps basic-auth credentials in the Keychain, one item per saved server.
/// Session cookies stay in each server's own website data store.
struct CredentialStore: Sendable {
    private let service = "com.wolfsblvt.sillytavern.basic-auth"

    func basicAuth(for server: UUID) -> BasicAuthCredential? {
        var query = baseQuery(server)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(BasicAuthCredential.self, from: data)
    }

    func saveBasicAuth(_ credential: BasicAuthCredential, for server: UUID) {
        guard let data = try? JSONEncoder().encode(credential) else { return }
        let query = baseQuery(server)
        let update: [String: Any] = [kSecValueData as String: data]
        if SecItemUpdate(query as CFDictionary, update as CFDictionary) == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            SecItemAdd(add as CFDictionary, nil)
        }
    }

    func removeBasicAuth(for server: UUID) {
        SecItemDelete(baseQuery(server) as CFDictionary)
    }

    private func baseQuery(_ server: UUID) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: server.uuidString,
        ]
    }
}
