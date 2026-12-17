import Foundation
import Observation

/// The saved servers and which one is active. Persisted in UserDefaults; it holds no secrets.
@MainActor
@Observable
final class ServerStore {
    private(set) var servers: [ServerProfile]
    private(set) var activeID: UUID?

    private let defaults: UserDefaults
    private static let serversKey = "servers.v1"
    private static let activeKey = "servers.active.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.serversKey),
           let decoded = try? JSONDecoder().decode([ServerProfile].self, from: data) {
            servers = decoded
        } else {
            servers = []
        }
        activeID = defaults.string(forKey: Self.activeKey).flatMap(UUID.init(uuidString:))
        if let activeID, !servers.contains(where: { $0.id == activeID }) {
            self.activeID = servers.first?.id
        }
    }

    var active: ServerProfile? {
        guard let activeID else { return nil }
        return servers.first { $0.id == activeID }
    }

    /// Adds a server, or returns the existing entry for the same address.
    @discardableResult
    func add(url: URL, name: String? = nil) -> ServerProfile {
        if let existing = servers.first(where: { $0.url == url }) {
            return existing
        }
        let profile = ServerProfile(name: name, url: url)
        servers.append(profile)
        save()
        return profile
    }

    func activate(_ id: UUID) {
        guard servers.contains(where: { $0.id == id }) else { return }
        activeID = id
        save()
    }

    func rename(_ id: UUID, to name: String) {
        guard let index = servers.firstIndex(where: { $0.id == id }) else { return }
        servers[index].name = name
        save()
    }

    func remove(_ id: UUID) {
        servers.removeAll { $0.id == id }
        if activeID == id { activeID = nil }
        save()
    }

    func deactivate() {
        activeID = nil
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(servers) {
            defaults.set(data, forKey: Self.serversKey)
        }
        defaults.set(activeID?.uuidString, forKey: Self.activeKey)
    }
}
