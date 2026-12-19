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
    /// Character cards another app handed over, until SillyTavern is there to import them.
    private(set) var openedCards: [PickedFile] = []
    private var importingCards = false

    init(servers: ServerStore? = nil, settings: AppSettings? = nil) {
        // Built here rather than as default arguments, which run outside the main actor.
        let servers = servers ?? ServerStore()
        self.servers = servers
        self.settings = settings ?? AppSettings()
        if let address = UserDefaults.standard.string(forKey: Self.serverURLArgument),
           let url = try? ServerAddress.normalize(address) {
            // Development and CI: `-STServerURL http://127.0.0.1:8000` connects there at launch, whatever was open last.
            connect(to: url)
        } else if let active = servers.active {
            start(active)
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
        UnreadReplies.shared.forget(profile.id)
        ReplyWaiter.shared.dismiss(profile.id)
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

    /// Takes a character card from Files or another app. It waits until a server is connected.
    func take(card url: URL) {
        guard url.isFileURL else { return }
        let card = PickedFile(contentsOf: url)
        // iOS leaves the app its own copy of the file. Nothing else removes it.
        if PickedFile.isHandedOverCopy(url) { try? FileManager.default.removeItem(at: url) }
        if let card { openedCards.append(card) }
        // SillyTavern imports nothing while it writes, so the card waits.
        if card == nil {
            runtime?.notice = "That file couldn’t be read."
        } else if runtime?.chat.generating == true {
            runtime?.notice = "The character is imported once SillyTavern has finished writing."
        }
    }

    /// Cards are waiting, and SillyTavern is there and free to import them.
    var canImportCards: Bool {
        guard let runtime, !openedCards.isEmpty else { return false }
        return runtime.isSettled && !runtime.chat.generating
    }

    /// Imports the waiting cards on the connected server and shows the new character.
    func importOpenedCards() async {
        guard !importingCards, canImportCards, let runtime else { return }
        importingCards = true
        defer { importingCards = false }
        // More can arrive while SillyTavern asks about a card's tags.
        while canImportCards, runtime === self.runtime {
            let cards = openedCards
            openedCards = []
            navigator.showSettings = false
            if let character = await runtime.importCards(cards), runtime === self.runtime {
                navigator.show(.profile(character), fromList: true)
            }
        }
    }

    private func start(_ profile: ServerProfile) {
        runtime?.disconnect()
        navigator = Navigator()
        let next = STRuntime(profile: profile)
        runtime = next
        next.connect()
    }
}
