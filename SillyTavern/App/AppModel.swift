import Foundation
import Observation

/// App-wide state: saved servers, the connected runtime, and the app's own display settings.
@MainActor
@Observable
final class AppModel {
    let servers: ServerStore
    let settings: AppSettings
    private(set) var runtime: STRuntime?
    /// Navigation belongs to one server's session; it starts fresh when the server changes.
    private(set) var navigator = Navigator()

    init(servers: ServerStore? = nil, settings: AppSettings? = nil) {
        // Built here rather than as default arguments, which run outside the main actor.
        let servers = servers ?? ServerStore()
        self.servers = servers
        self.settings = settings ?? AppSettings()
        if let active = servers.active {
            start(active)
        } else if let address = UserDefaults.standard.string(forKey: Self.serverURLArgument),
                  let url = try? ServerAddress.normalize(address) {
            // Development and CI: `-STServerURL http://127.0.0.1:8000` connects at launch.
            connect(to: url)
        }
    }

    static let serverURLArgument = "STServerURL"

    /// Connects to a server address the user entered or picked.
    func connect(to url: URL) {
        let profile = servers.add(url: url)
        servers.activate(profile.id)
        start(profile)
    }

    func switchTo(_ profile: ServerProfile) {
        guard profile.id != runtime?.profile.id else { return }
        servers.activate(profile.id)
        start(profile)
    }

    /// Takes a server off the list, and its saved password out of the Keychain.
    func forget(_ profile: ServerProfile) {
        servers.remove(profile.id)
        CredentialStore().removeBasicAuth(for: profile.id)
    }

    /// Back to the connection screen without forgetting the server or its session.
    func leaveServer() {
        runtime?.disconnect()
        runtime = nil
        servers.deactivate()
    }

    func signOut() async {
        guard let runtime else { return }
        await runtime.signOut()
        self.runtime = nil
        servers.deactivate()
    }

    /// Opens the chat a notification was about, on its own server.
    func open(_ ticket: ReplyTicket, wide: Bool) {
        guard let profile = servers.servers.first(where: { $0.id == ticket.server }), let subject = ticket.subject else { return }
        switchTo(profile)
        navigator.showSettings = false
        // After a fresh start the layout hasn't told the navigator yet.
        navigator.wide = wide
        navigator.show(.chat(subject), fromList: true)
        runtime?.openOnceReady(subject, chatFile: ticket.chatId)
    }

    private func start(_ profile: ServerProfile) {
        runtime?.disconnect()
        navigator = Navigator()
        let next = STRuntime(profile: profile)
        runtime = next
        next.connect()
    }
}
