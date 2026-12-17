import Foundation
import Security

/// HTTP basic-auth credentials for one server.
struct BasicAuthCredential: Codable, Equatable, Sendable {
    var user: String
    var password: String

    var headerValue: String {
        "Basic " + Data("\(user):\(password)".utf8).base64EncodedString()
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
