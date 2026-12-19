import Foundation
import Network
import Observation
import SwiftUI
import UIKit
import WebKit

/// Why a connection didn't come up, in words the connection screen can act on.
enum ConnectionFailure: Equatable, Sendable {
    /// Nothing answered: wrong address, server down, or this device can't reach it.
    case unreachable(String)
    /// SillyTavern answered but its whitelist refused this device.
    case refused
    /// It answered, but not as a SillyTavern the app can work with.
    case notSillyTavern(String)
    /// The page loaded but the companion adapter never reported ready.
    case adapterTimeout
    /// The companion adapter stopped with an error while it started.
    case adapterFailed(String)
    /// This SillyTavern lacks APIs the app needs; it has to be updated.
    case outdated(version: String?, missing: [String])

    /// The server's own page is there; only the app's screens can't work with it.
    var leavesThePageUsable: Bool {
        switch self {
        case .adapterTimeout, .adapterFailed, .outdated: true
        case .unreachable, .refused, .notSillyTavern: false
        }
    }
}

/// The connection's lifecycle as the UI shows it.
enum ConnectionPhase: Equatable, Sendable {
    case loading
    /// SillyTavern shows its own sign-in page (user accounts); the user signs in on that page.
    case signIn
    /// A brand-new SillyTavern asks for first-run setup (the persona name) in its own page.
    case setup
    case ready
    case reconnecting
    /// The session was up, but the server can't be reached right now. What's on screen stays readable,
    /// and the app keeps trying.
    case offline
    /// Full SillyTavern without the app's own screens, because those can't work with this server.
    case fullOnly
    case failed(ConnectionFailure)

    /// The native screens show the session: connected, or holding it while the connection comes back.
    var showsSession: Bool { self == .ready || self == .reconnecting || self == .offline }
}

/// How the retained page is presented.
enum PagePresentation: String, Sendable {
    /// The transcript only, framed by native chrome.
    case companion
    /// The original SillyTavern interface.
    case full
}

/// A pending HTTP basic-auth question from the server.
struct BasicAuthRequest: Identifiable {
    let id = UUID()
    let realm: String?
    let host: String
    let failedBefore: Bool
    fileprivate let answer: (URLCredential?) -> Void
}

/// One connected SillyTavern server: its single retained page, the bridge into it,
/// and the projections of server state the native screens draw.
@MainActor
@Observable
final class STRuntime: NSObject {
    let profile: ServerProfile
    let webView: WKWebView
    let placement: WebViewPlacement
    let images: ServerImageLoader

    private(set) var phase: ConnectionPhase = .loading
    private(set) var presentation: PagePresentation = .companion
    /// How much of the page the app's bars and the keyboard cover.
    private var transcriptInsets: (top: CGFloat, bottom: CGFloat) = (0, 0)
    private(set) var snapshot: STSnapshot?
    private(set) var personas = STPersonas()
    /// SillyTavern waits for the user to pick one of several connected personas.
    private(set) var personaAsk: STPersonaAsk?
    /// The popup of SillyTavern or an extension that is on top now and waits for an answer.
    private(set) var popup: STPopup?
    /// The panel that opened in the page, in place of the chat.
    private(set) var panel: STPanel?
    /// More buttons that a button opened while no sheet of the app was up to show them.
    var actionMenu: STActionMenu?
    /// What extensions keep in view, in SillyTavern's order. The page sends them again after it loaded again.
    private(set) var statusLines: [STStatusLine] = []
    private(set) var theme: STTheme = .fallback
    private(set) var recentChats: [STRecentChat] = []
    private(set) var recentChatsLoaded = false
    private(set) var chat: STChatState = .none
    /// The open chat when nothing was being written in it last.
    private var settledChat: STChatState = .none
    /// The chat the user is looking at, if any. New messages in it are read.
    var threadOnScreen: STThread? {
        didSet { if let threadOnScreen { UnreadReplies.shared.clear(threadOnScreen, on: profile.id) } }
    }
    private(set) var quickReplies: [STQuickReplySet] = []
    /// Replies the server finishes without the page.
    private var pendingReplies = STPendingReplies()
    /// The same as requests that end when the reply is there, ready for when the user leaves the app.
    private var replyRequests: [ReplyRequest] = []
    /// What to tell the user about while they are away from the app; nil while they are in it.
    private var away: (replies: Bool, failures: Bool)?
    /// A reply was still being written when the app went to the background.
    private var leftDuringReply = false
    private var backgroundTime = UIBackgroundTaskIdentifier.invalid
    private(set) var commands: [STCommand] = []
    private(set) var macros: [STMacro] = []
    private(set) var aiConfig: STAIConfig?
    /// The active SillyTavern background, drawn behind native screens.
    private(set) var background: URL?
    /// A message deletion waiting out its undo window.
    private(set) var pendingDelete: PendingDelete?
    /// The character or group the app is asking SillyTavern to open, until it answers.
    private(set) var requestedSubject: STSubject?
    /// Chat switches under way. Until they are done, no chat counts as open.
    private var switches = 0
    /// What the user has typed and not sent, for each chat, for as long as the app runs. The open chat's draft is
    /// also the text in SillyTavern's chat box, so Quick Replies, commands and extensions work with it.
    var drafts: [STThread: String] = [:] {
        didSet { if drafts != oldValue { shareDraftSoon() } }
    }
    /// Counts the drafts the page changed. The composer's cursor then starts afresh.
    private(set) var pageDrafts = 0
    private var draftSharing: Task<Void, Never>?
    /// What the page did to the chat box while a message was on its way.
    private var heldDraftChange: STDraftChange?
    /// A message is on its way and SillyTavern hasn't taken it yet.
    private(set) var sending = false
    /// In a group, the member (by avatar) who answers the user's next messages; nil leaves it to the
    /// group's reply order. It holds until changed or another chat opens.
    var nextSpeaker: String?
    var basicAuthRequest: BasicAuthRequest?
    var messageMenu: STMessageMenuRequest?
    /// A short message for a failed action, shown as a transient banner.
    var notice: String?
    /// The app's display settings the page applies to the transcript (see AppSettings.pageOptions).
    var pageOptions: [String: Any] = [:] {
        didSet { if phase.showsSession { setPresentation(presentation) } }
    }

    /// Calls reach the page only while it is this server's SillyTavern and has reported ready.
    var bridge: STBridge {
        STBridge(webView: webView, origin: pageIsReady && pendingNavigation == nil ? origin.serialized : nil)
    }

    /// The chat shown for a character or group, or nil while SillyTavern is still opening it or has
    /// another one open.
    func openThread(of subject: STSubject) -> STThread? {
        guard !isSwitching, let thread = chat.thread, thread.subject == subject else { return nil }
        return thread
    }

    private var isSwitching: Bool { switches > 0 || reopenAfterLoad != nil }

    /// The page shows the chat it means to show, so the app's chat screen can follow it.
    var isSettled: Bool { phase == .ready && presentation == .companion && !isSwitching }

    struct PendingDelete: Equatable {
        let ref: Int
    }

    private var readyTimeout: Task<Void, Never>?
    /// When the page that is loading now has to be ready, however lively it is.
    private var readyDeadline = ContinuousClock.now
    private var deleteCommit: Task<Void, Never>?
    private let credentials: CredentialStore
    private let origin: ServerOrigin
    /// The document on screen reported ready. A new document has to do that for itself.
    private var pageIsReady = false
    /// A load that hasn't replaced the document on screen yet.
    private var pendingNavigation: WKNavigation?
    private let network = NWPathMonitor()
    private var offlineRetry: Task<Void, Never>?
    /// The page has to be loaded again before it can answer: its process ended, or a reload failed.
    private var pageNeedsLoad = false
    /// The chat that was open when the page reloaded, to open again once it is back.
    private var reopenAfterLoad: (subject: STSubject, chatId: String?, message: Int?)?

    init(profile: ServerProfile, credentials: CredentialStore = CredentialStore()) {
        self.profile = profile
        self.credentials = credentials
        self.origin = ServerOrigin(profile.url)

        let configuration = WKWebViewConfiguration()
        // One isolated website data store per server, so sessions never mix.
        let dataStore = WKWebsiteDataStore(forIdentifier: profile.id)
        configuration.websiteDataStore = dataStore
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.defaultWebpagePreferences.preferredContentMode = .mobile
        let controller = WKUserContentController()
        configuration.userContentController = controller

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = false
        // "Search in this chat" is the system find bar over the transcript SillyTavern renders.
        webView.isFindInteractionEnabled = true
        #if DEBUG
        webView.isInspectable = true
        #endif
        self.webView = webView
        self.placement = WebViewPlacement(webView: webView)
        self.images = ServerImageLoader(baseURL: profile.url, dataStore: dataStore)
        super.init()

        for script in CompanionScripts.userScripts() {
            controller.addUserScript(script)
        }
        controller.add(WeakMessageHandler(self), contentWorld: .page, name: CompanionScripts.handlerName)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        images.basicAuth = credentials.basicAuth(for: profile.id)
        network.pathUpdateHandler = { [weak self] path in
            let satisfied = path.status == .satisfied
            Task { @MainActor in self?.networkChanged(satisfied: satisfied) }
        }
        network.start(queue: .main)
    }

    // MARK: Lifecycle

    func connect() {
        phase = .loading
        webView.load(URLRequest(url: profile.url))
        armReadyTimeout()
    }

    /// Loads the page again. The chat that was open opens again once SillyTavern is ready.
    func reconnect() {
        rememberOpenChat()
        phase = snapshot == nil ? .loading : .reconnecting
        if webView.url == nil {
            webView.load(URLRequest(url: profile.url))
        } else {
            webView.reload()
        }
        armReadyTimeout()
    }

    private func rememberOpenChat() {
        if reopenAfterLoad == nil, let subject = chat.subject {
            reopenAfterLoad = (subject, chat.chatId, nil)
        }
    }

    private func reopenChat() {
        guard let reopen = reopenAfterLoad else { return }
        Task {
            await open(reopen.subject, chatFile: reopen.chatId, message: reopen.message)
            reopenAfterLoad = nil
        }
    }

    /// Opens a chat now, or as soon as SillyTavern is there.
    func openOnceReady(_ subject: STSubject, chatFile: String, message: Int? = nil) {
        if bridge.origin != nil, phase == .ready {
            Task { await open(subject, chatFile: chatFile, message: message) }
        } else {
            reopenAfterLoad = (subject, chatFile, message)
        }
    }

    func disconnect() {
        endBackgroundTime()
        ReplyWaiter.shared.stop()
        readyTimeout?.cancel()
        offlineRetry?.cancel()
        network.cancel()
        webView.stopLoading()
        webView.configuration.userContentController.removeAllScriptMessageHandlers()
    }

    // MARK: Connection health

    /// Asks the server, through the page, whether it answers, and moves between ready and offline.
    /// The page stays as it is when the server comes back; only a page that is gone is loaded again.
    func checkConnection() async {
        guard phase == .ready || phase == .offline else { return }
        if pageNeedsLoad {
            reconnect()
            return
        }
        struct Ping: Decodable, Sendable { var reachable: Bool }
        do {
            let ping = try await bridge.call("ping", as: Ping.self)
            if ping.reachable {
                guard phase == .offline else { return }
                offlineRetry?.cancel()
                phase = .ready
                reopenChat()
                await refreshAll()
            } else {
                goOffline()
            }
        } catch STBridgeError.notReady where pendingNavigation != nil {
            // It is already loading again.
        } catch {
            // The page no longer answers at all.
            pageNeedsLoad = true
            reconnect()
        }
    }

    private func networkChanged(satisfied: Bool) {
        if !satisfied, phase == .ready {
            goOffline()
        } else if satisfied, phase == .offline {
            Task { await checkConnection() }
        }
    }

    /// Holds the session on screen and tries again every little while, as well as when the network
    /// changes, the app comes to the foreground or the user taps Retry.
    private func goOffline() {
        guard snapshot != nil else { return }
        readyTimeout?.cancel()
        phase = .offline
        offlineRetry?.cancel()
        offlineRetry = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                guard let self, !Task.isCancelled, self.phase == .offline else { return }
                await self.checkConnection()
            }
        }
    }

    /// Signs out of this server: removes its session cookies and saved basic-auth credentials.
    func signOut() async {
        disconnect()
        ReplyWaiter.shared.dismiss(profile.id)
        credentials.removeBasicAuth(for: profile.id)
        let store = webView.configuration.websiteDataStore
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        await store.removeData(ofTypes: types, modifiedSince: .distantPast)
        images.clear()
    }

    /// Gives up on a page that shows no sign of life for 45 seconds, or isn't ready after three minutes.
    /// SillyTavern itself can need longer than 45 seconds on a slow connection or device.
    private func armReadyTimeout(stillLoading: Bool = false) {
        readyTimeout?.cancel()
        if !stillLoading { readyDeadline = .now + .seconds(180) }
        let end = min(.now + .seconds(45), readyDeadline)
        readyTimeout = Task { [weak self] in
            try? await Task.sleep(until: end)
            guard let self, !Task.isCancelled else { return }
            guard self.phase == .loading || self.phase == .reconnecting else { return }
            if self.snapshot != nil {
                // Keep the session on screen and keep trying rather than replacing it with an error.
                self.pageNeedsLoad = true
                self.goOffline()
            } else {
                self.phase = .failed(.adapterTimeout)
            }
        }
    }

    // MARK: Replies while the user is away

    /// The user is leaving the app, or only looks at something over it. From here on iOS waits for the replies.
    /// That holds without notifications too, as the app is woken to let a group's turn go on.
    func leave(notifyReplies: Bool, notifyFailures: Bool) {
        guard away == nil else { return }
        away = (notifyReplies, notifyFailures)
        ReplyWaiter.shared.onAnswer = { [weak self] in self?.pickUpReply() }
        waitForReplies()
    }

    /// Keeps the page going for as long as iOS allows, about half a minute. Many replies are done by then.
    func enterBackground() {
        guard chat.generating || !pendingReplies.replies.isEmpty else { return }
        leftDuringReply = true
        keepPageRunning()
    }

    /// iOS has woken the app because a reply is there. The page gets the time to take it over, to save the chat and to
    /// ask for what comes next, such as the next member's reply in a group. iOS then waits for that one too.
    private func pickUpReply() {
        guard away != nil, UIApplication.shared.applicationState == .background else { return }
        keepPageRunning()
    }

    /// The app's own time in the background isn't enough: WebKit pauses a page nobody sees, unless the app waits for
    /// an answer from it.
    private func keepPageRunning() {
        guard backgroundTime == .invalid else { return }
        let time = UIApplication.shared.beginBackgroundTask(withName: "Reply") { [weak self] in
            MainActor.assumeIsolated { self?.endBackgroundTime() }
        }
        guard time != .invalid else { return }
        backgroundTime = time
        Task {
            try? await bridge.run("untilQuiet")
            // The answer can come after iOS has paused everything in between.
            if backgroundTime == time { endBackgroundTime() }
        }
    }

    /// The user is back. Says whether a reply was being written when they left.
    func comeBack() -> Bool {
        defer { leftDuringReply = false }
        away = nil
        endBackgroundTime()
        ReplyWaiter.shared.stop()
        ReplyNotifications.shared.clear()
        return leftDuringReply
    }

    private func endBackgroundTime() {
        guard backgroundTime != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTime)
        backgroundTime = .invalid
    }

    private func apply(pending: STPendingReplies) {
        pendingReplies = pending
        replyRequests = []
        guard !pending.replies.isEmpty else { return }
        Task {
            let cookies = await webView.configuration.websiteDataStore.httpCookieStore.allCookies()
            guard pendingReplies == pending else { return }
            replyRequests = pending.replies.map { reply in
                let group = reply.groupId.map { name(of: .group($0)) }
                let ticket = ReplyTicket(reply, server: profile.id, speaker: character(reply.avatar)?.name ?? group ?? "SillyTavern", group: group)
                return ReplyRequest(ticket: ticket, server: profile.url, headers: pending.headers, cookies: cookies)
            }
            // SillyTavern may ask for the reply only after the user has left.
            waitForReplies()
        }
    }

    private func waitForReplies() {
        guard let away else { return }
        ReplyWaiter.shared.wait(for: replyRequests.map { request in
            var request = request
            request.ticket.announcesReply = away.replies
            request.ticket.announcesFailure = away.failures
            return request
        })
    }

    // MARK: Presentation

    func setPresentation(_ presentation: PagePresentation, panel: String? = nil) {
        // Full SillyTavern opens with the draft in its chat box, and has the box to itself from then on.
        let draft = presentation == .full && self.presentation == .companion ? chat.thread : nil
        self.presentation = presentation
        Task {
            if let draft { await shareDraft(of: draft) }
            var args: [String: Any] = ["mode": presentation.rawValue, "options": pageOptions]
            if let panel { args["panel"] = panel }
            try? await bridge.run("setPresentation", args)
        }
    }

    /// Keeps the transcript's text clear of the native bars floating over it.
    func setTranscriptInsets(top: CGFloat, bottom: CGFloat) {
        transcriptInsets = (top, bottom)
        sendTranscriptInsets()
    }

    private func sendTranscriptInsets() {
        guard phase.showsSession else { return }
        let (top, bottom) = transcriptInsets
        Task { try? await bridge.run("setInsets", ["top": Double(top), "bottom": Double(bottom)]) }
    }

    // MARK: Events from the page

    fileprivate func receive(_ body: Any) {
        guard let json = body as? String, let data = json.data(using: .utf8),
              let event = try? JSONDecoder().decode(STBridgeEvent.self, from: data) else { return }
        let decoder = JSONDecoder()
        switch event.type {
        case "ready":
            guard let envelope = try? decoder.decode(STBridgeEnvelope<STSnapshot>.self, from: data) else {
                phase = .failed(.notSillyTavern("The SillyTavern page sent an unexpected start-up message."))
                return
            }
            readyTimeout?.cancel()
            offlineRetry?.cancel()
            pageNeedsLoad = false
            pageIsReady = true
            forgetHeldMessages()
            apply(snapshot: envelope.payload)
            if phase == .setup { presentation = .companion }
            phase = .ready
            setPresentation(presentation)
            // A page that loaded again doesn't know them, and they need not change for a while.
            sendTranscriptInsets()
            shareDraftSoon()
            Task { await refreshAll() }
            reopenChat()
        case "loading":
            if phase == .loading || phase == .reconnecting { armReadyTimeout(stillLoading: true) }
        case "notice":
            struct Notice: Decodable, Sendable { var text: String }
            if let envelope = try? decoder.decode(STBridgeEnvelope<Notice>.self, from: data) {
                notice = envelope.payload.text
            }
        case "setup":
            readyTimeout?.cancel()
            phase = .setup
            presentation = .full
        case "unsupported":
            // The user already chose full SillyTavern; it says this again whenever it loads.
            guard phase != .fullOnly else { return }
            struct Unsupported: Decodable, Sendable { var version: String?; var missing: [String]; var error: String? }
            readyTimeout?.cancel()
            let payload = (try? decoder.decode(STBridgeEnvelope<Unsupported>.self, from: data))?.payload
            if let error = payload?.error {
                phase = .failed(.adapterFailed(error))
            } else {
                phase = .failed(.outdated(version: payload?.version, missing: payload?.missing ?? []))
            }
        case "background":
            struct Background: Decodable, Sendable { var url: String? }
            if let envelope = try? decoder.decode(STBridgeEnvelope<Background>.self, from: data) {
                background = envelope.payload.url.flatMap { images.url(forServerPath: $0) }
            }
        case "snapshot":
            if let envelope = try? decoder.decode(STBridgeEnvelope<STSnapshot>.self, from: data) {
                apply(snapshot: envelope.payload)
            }
        case "personas":
            if let envelope = try? decoder.decode(STBridgeEnvelope<STPersonas>.self, from: data) {
                personas = envelope.payload
            }
        case "statusLines":
            struct Lines: Decodable, Sendable { var lines: [STStatusLine] }
            if let envelope = try? decoder.decode(STBridgeEnvelope<Lines>.self, from: data) {
                statusLines = envelope.payload.lines
            }
        case "actionOpened":
            if let envelope = try? decoder.decode(STBridgeEnvelope<STActionResult>.self, from: data) {
                Task { await follow(late: envelope.payload) }
            }
        case "personaAsk":
            struct Question: Decodable, Sendable { var ask: STPersonaAsk? }
            if let envelope = try? decoder.decode(STBridgeEnvelope<Question>.self, from: data) {
                personaAsk = envelope.payload.ask
            }
        case "popup":
            struct Top: Decodable, Sendable { var popup: STPopup? }
            if let envelope = try? decoder.decode(STBridgeEnvelope<Top>.self, from: data) {
                popup = envelope.payload.popup
            }
        case "panel":
            struct Top: Decodable, Sendable { var panel: STPanel? }
            if let envelope = try? decoder.decode(STBridgeEnvelope<Top>.self, from: data) {
                panel = envelope.payload.panel
            }
        case "draft":
            if let envelope = try? decoder.decode(STBridgeEnvelope<STDraftChange>.self, from: data) {
                apply(draft: envelope.payload)
            }
        case "theme":
            if let envelope = try? decoder.decode(STBridgeEnvelope<STThemeSettings>.self, from: data) {
                theme = envelope.payload.theme
            }
        case "chat":
            if let envelope = try? decoder.decode(STBridgeEnvelope<STChatState>.self, from: data) {
                apply(chat: envelope.payload)
            }
        case "pendingReplies":
            if let envelope = try? decoder.decode(STBridgeEnvelope<STPendingReplies>.self, from: data) {
                apply(pending: envelope.payload)
            }
        case "recentChanged":
            Task { await refreshRecentChats() }
        case "aiConfig":
            if let envelope = try? decoder.decode(STBridgeEnvelope<STAIConfig>.self, from: data) {
                aiConfig = envelope.payload
            }
        case "quickReplies":
            Task { await refreshQuickReplies() }
        case "messageMenu":
            if let envelope = try? decoder.decode(STBridgeEnvelope<STMessageMenuRequest>.self, from: data) {
                messageMenu = envelope.payload
            }
        case "leaveFull":
            presentation = .companion
        default:
            break
        }
    }

    private func apply(chat state: STChatState) {
        let changedChat = state.thread != chat.thread
        chat = state
        if changedChat {
            settledChat = state
        } else if !state.generating {
            if let index = state.newMessages(since: settledChat), let thread = state.thread, thread != threadOnScreen {
                UnreadReplies.shared.mark(thread, from: index, on: profile.id)
            }
            settledChat = state
        }
        if changedChat {
            nextSpeaker = nil
            messageMenu = nil
            actionMenu = nil
            shareDraftSoon()
            Task { await refreshQuickReplies() }
        }
    }

    // MARK: Drafts

    /// Puts the open chat's draft into SillyTavern's chat box once the user pauses.
    private func shareDraftSoon() {
        draftSharing?.cancel()
        draftSharing = Task {
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled, !sending, presentation == .companion, let thread = chat.thread else { return }
            await shareDraft(of: thread)
        }
    }

    private func shareDraft(of thread: STThread) async {
        // The page refuses this when it has another chat open. That chat's draft follows on its own.
        try? await bridge.run("setDraft", ["text": drafts[thread] ?? "", "thread": thread.arguments])
    }

    private func apply(draft change: STDraftChange) {
        guard !sending else { heldDraftChange = change; return }
        guard let thread = change.thread else { return }
        let draft = drafts[thread] ?? ""
        let text = change.applied(to: draft)
        guard text != draft else { return }
        pageDrafts += 1
        drafts[thread] = text.isEmpty ? nil : text
    }

    // MARK: Buttons and panels of extensions

    /// The buttons extensions offer for the open chat, or for the message the app holds under this number.
    func actions(ref: Int? = nil) async -> [STAction] {
        guard chat.thread != nil else { return [] }
        var args: [String: Any] = [:]
        if let ref { args["ref"] = ref }
        // Without them the app's own rows still work, so a failure isn't worth a message.
        return (try? await bridge.call("actions", args, as: [STAction].self)) ?? []
    }

    /// Uses a button and says what it opened; nil if that failed.
    func use(_ action: STAction) async -> STActionResult? {
        await runAction(["key": action.key])
    }

    /// Uses a status line and says what it opened; nil if that failed.
    func use(_ line: STStatusLine) async -> STActionResult? {
        await runAction(["line": line.id])
    }

    private func runAction(_ target: [String: Any]) async -> STActionResult? {
        guard let thread = chat.thread else { return nil }
        // Some work with the text in the chat box.
        await shareDraft(of: thread)
        do {
            let args = target.merging(["thread": thread.arguments]) { _, new in new }
            return try await bridge.call("runAction", args, as: STActionResult.self)
        } catch {
            notice = error.localizedDescription
            return nil
        }
    }

    /// Shows what a button opened only after its sheet had closed, because it loads something first.
    private func follow(late result: STActionResult) async {
        let thread = threadOnScreen
        await Self.sheetsHaveLeft()
        guard presentation == .companion, thread != nil, threadOnScreen == thread else {
            // The user has left the chat it belongs to.
            return await closeActionMenus(all: true)
        }
        switch result.opens {
        case .menu: actionMenu = result.menu
        case .drawer: openFull()
        default: break
        }
    }

    /// Folds up the submenu that opened last, or all of them, in the page.
    func closeActionMenus(all: Bool = false) async {
        try? await bridge.run("closeActionMenus", ["all": all])
    }

    /// Opens the file picker a button asked for while the app's sheet was still in the way.
    func openHeldFilePicker() async { await perform("openHeldFilePicker") }

    func closePanel() async { await perform("closePanel") }

    // MARK: Popups

    /// Answers a popup with one of its buttons. SillyTavern closes it, or keeps it open and says why.
    func answerPopup(_ id: String, button: String, values: [String: String]) async {
        await perform("answerPopup", ["id": id, "button": button, "values": values])
    }

    func setPopupField(_ id: String, key: String, value: String) async {
        // The popup may have closed meanwhile; then there is nothing to tell.
        try? await bridge.run("setPopupField", ["id": id, "key": key, "value": value])
    }

    func cancelPopup(_ id: String) async { await perform("cancelPopup", ["id": id]) }

    /// Leaves only the page's popup visible in the page, between the given insets.
    func setPopupStage(_ on: Bool, top: CGFloat = 0, bottom: CGFloat = 0) async {
        try? await bridge.run("setPopupStage", ["on": on, "top": Double(top), "bottom": Double(bottom)])
    }

    /// The adapter's message numbers start over with every page load.
    private func forgetHeldMessages() {
        messageMenu = nil
        personaAsk = nil
        popup = nil
        panel = nil
        actionMenu = nil
        deleteCommit?.cancel()
        if pendingDelete != nil {
            pendingDelete = nil
            notice = "SillyTavern loaded again before the message was deleted, so it is still there."
        }
    }

    private func apply(snapshot: STSnapshot) {
        self.snapshot = snapshot
        personas = snapshot.personas
        theme = snapshot.theme.theme
        background = snapshot.background.flatMap { images.url(forServerPath: $0) }
    }

    // MARK: Reads

    func refreshAll() async {
        async let recent: Void = refreshRecentChats()
        async let replies: Void = refreshQuickReplies()
        async let registry: Void = refreshRegistries()
        async let config: Void = refreshAIConfig()
        _ = await (recent, replies, registry, config)
    }

    func refreshSnapshot() async {
        if let value = try? await bridge.call("snapshot", as: STSnapshot.self) {
            apply(snapshot: value)
        }
    }

    func refreshRecentChats() async {
        if let value = try? await bridge.call("recentChats", as: [STRecentChat].self) {
            recentChats = value
            recentChatsLoaded = true
        }
    }

    func refreshQuickReplies() async {
        if let value = try? await bridge.call("quickReplies", as: [STQuickReplySet].self) {
            quickReplies = value
        }
    }

    func refreshRegistries() async {
        if let value = try? await bridge.call("commands", as: [STCommand].self) { commands = value }
        if let value = try? await bridge.call("macros", as: [STMacro].self) { macros = value }
    }

    func refreshAIConfig() async {
        if let value = try? await bridge.call("aiConfig", as: STAIConfig.self) { aiConfig = value }
    }

    /// Chats whose messages contain the query, latest first, or nil when the search failed.
    func searchChats(_ query: String) async -> [STChatMatch]? {
        try? await bridge.call("searchChats", ["query": query], as: [STChatMatch].self)
    }

    func chats(of subject: STSubject) async -> [STChatFile] {
        let found: [STChatFile]?
        switch subject {
        case .character(let avatar):
            found = try? await bridge.call("characterChats", ["avatar": avatar], as: [STChatFile].self)
        case .group(let id):
            found = try? await bridge.call("groupChats", ["id": id], as: [STChatFile].self)
        }
        guard let chats = found else { return [] }
        // A chat that was deleted or renamed anywhere would keep its dot for good.
        UnreadReplies.shared.keep(only: chats.map(\.fileName), of: subject, on: profile.id)
        return chats
    }

    func isUnread(_ subject: STSubject, chatFile: String) -> Bool {
        UnreadReplies.shared.contains(STThread(subject: subject, chatId: chatFile), on: profile.id)
    }

    func sprites(of character: STCharacter) async -> STSprites? {
        try? await bridge.call("sprites", ["name": character.name], as: STSprites.self)
    }

    // MARK: Lookups

    func character(_ avatar: String?) -> STCharacter? {
        guard let avatar else { return nil }
        return snapshot?.characters.first { $0.avatar == avatar }
    }

    func group(_ id: String?) -> STGroup? {
        guard let id else { return nil }
        return snapshot?.groups.first { $0.id == id }
    }

    func name(of subject: STSubject) -> String {
        switch subject {
        case .character(let avatar): character(avatar)?.name ?? avatar
        case .group(let id): group(id)?.name ?? "Group"
        }
    }

    func avatarURL(of subject: STSubject) -> URL? {
        switch subject {
        case .character(let avatar): images.avatarThumbnail(file: avatar)
        case .group(let id): group(id)?.members.first.flatMap { images.avatarThumbnail(file: $0) }
        }
    }

    func personaAvatarURL(_ persona: STPersona?) -> URL? {
        guard let persona else { return nil }
        var components = URLComponents()
        components.path = "/thumbnail"
        components.queryItems = [URLQueryItem(name: "type", value: "persona"), URLQueryItem(name: "file", value: persona.avatar)]
        return components.string.flatMap { images.url(forServerPath: $0) }
    }

    // MARK: Actions

    /// Runs a bridge action and surfaces a failure as a notice instead of failing silently.
    func perform(_ method: String, _ args: [String: Any] = [:]) async {
        do {
            try await bridge.run(method, args)
        } catch {
            notice = error.localizedDescription
        }
    }

    /// Runs a bridge action that belongs to the chat on screen. The page refuses it if it has another one open.
    private func performInChat(_ method: String, _ args: [String: Any] = [:]) async {
        guard let thread = chat.thread else { return }
        await perform(method, args.merging(["thread": thread.arguments]) { own, _ in own })
    }

    /// With a message, the chat shows where that one begins instead of its end.
    func open(_ subject: STSubject, chatFile: String? = nil, message: Int? = nil) async {
        var args = Self.arguments(for: subject)
        if let chatFile { args["chat"] = chatFile }
        if let message { args["message"] = message }
        await switchChat(to: subject, "openChat", args)
    }

    /// Opens one of the listed chats, where its new messages begin if it has any. Showing the chat clears its mark,
    /// so that is looked up first.
    func openListed(_ subject: STSubject, chatFile: String) {
        let message = UnreadReplies.shared.beginning(of: STThread(subject: subject, chatId: chatFile), on: profile.id)
        Task { await open(subject, chatFile: chatFile, message: message) }
    }

    /// Starts a new chat with a character or group, optionally on one of the alternate greetings.
    func newChat(with subject: STSubject, greeting: Int? = nil) async {
        var args = Self.arguments(for: subject)
        if let greeting { args["greeting"] = greeting }
        await switchChat(to: subject, "newChat", args)
    }

    /// Has SillyTavern import character card files, and names the last new character, if any.
    /// SillyTavern itself says which files it couldn't read.
    func importCards(_ files: [PickedFile]) async -> STSubject? {
        let entries = files.map { ["name": $0.name, "type": $0.type, "base64": $0.data.base64EncodedString()] }
        do {
            let avatars = try await bridge.call("importCards", ["files": entries], as: [String].self)
            await refreshSnapshot()
            return avatars.last.map { .character($0) }
        } catch {
            notice = error.localizedDescription
            return nil
        }
    }

    private func switchChat(to subject: STSubject, _ method: String, _ args: [String: Any]) async {
        requestedSubject = subject
        switches += 1
        defer {
            switches -= 1
            if switches == 0 { requestedSubject = nil }
        }
        await commitPendingDelete()
        do {
            apply(chat: try await bridge.call(method, args, as: STChatState.self))
        } catch {
            notice = error.localizedDescription
        }
    }

    private static func arguments(for subject: STSubject) -> [String: Any] {
        switch subject {
        case .character(let avatar): ["avatar": avatar]
        case .group(let id): ["groupId": id]
        }
    }

    /// Sends a chat's draft. The draft stays until SillyTavern has taken it: if the page shows another chat,
    /// is writing, has no AI connected or is gone, the words are still there to send again.
    func sendDraft(in thread: STThread) async {
        guard !sending else { return }
        sending = true
        defer {
            sending = false
            if let change = heldDraftChange {
                heldDraftChange = nil
                apply(draft: change)
            }
            shareDraftSoon()
        }
        let text = drafts[thread] ?? ""
        var args: [String: Any] = ["text": text, "thread": thread.arguments]
        if chat.groupId != nil, let nextSpeaker, chat.groupMembers.contains(nextSpeaker) { args["speaker"] = nextSpeaker }
        do {
            try await bridge.run("send", args)
            // Anything typed in the meantime stays.
            if let draft = drafts[thread], draft.hasPrefix(text) {
                drafts[thread] = draft == text ? nil : String(draft.dropFirst(text.count))
            }
        } catch {
            notice = error.localizedDescription
        }
    }

    /// Puts picked files into SillyTavern's send form, where they wait for the next message.
    func attach(_ files: [PickedFile], in thread: STThread) async {
        guard !files.isEmpty else { return }
        let entries = files.map { ["name": $0.name, "type": $0.type, "base64": $0.data.base64EncodedString()] }
        await changeAttachments("attachFiles", ["files": entries, "thread": thread.arguments])
    }

    func clearAttachments() async {
        guard let thread = chat.thread else { return }
        await changeAttachments("clearAttachments", ["thread": thread.arguments])
    }

    private func changeAttachments(_ method: String, _ args: [String: Any]) async {
        do {
            chat.attachments = try await bridge.call(method, args, as: [STAttachment].self)
        } catch {
            notice = error.localizedDescription
        }
    }

    func stop() async { await perform("stop") }
    func swipe(_ direction: SwipeDirection) async { await performInChat("swipe", ["direction": direction.rawValue]) }
    /// A new reply for the last message. There is no Regenerate or Continue; this replaces both.
    func newSwipe() async { await performInChat("newSwipe") }
    /// A reply to the user's last message, when the chat ends with it. The draft stays as it is.
    func getReply() async {
        var args: [String: Any] = [:]
        if chat.groupId != nil, let nextSpeaker, chat.groupMembers.contains(nextSpeaker) { args["speaker"] = nextSpeaker }
        await performInChat("getReply", args)
    }

    func runQuickReply(_ reply: STQuickReply) async {
        // Quick Replies add to what is in the chat box, or send it along.
        if let thread = chat.thread { await shareDraft(of: thread) }
        await performInChat("runQuickReply", ["set": reply.setName, "id": reply.id])
    }

    func setPinned(_ reply: STQuickReply, pinned: Bool) async {
        await perform("setQuickReplyPinned", ["set": reply.setName, "id": reply.id, "pinned": pinned])
        await refreshQuickReplies()
    }

    func messageAction(_ action: MessageAction, ref: Int) async {
        if action == .openInSillyTavern {
            if let thread = chat.thread { await shareDraft(of: thread) }
            presentation = .full
        }
        await perform("messageAction", ["action": action.rawValue, "ref": ref])
    }

    /// Opens SillyTavern's own message editor in place, in the transcript.
    func editMessage(ref: Int) async {
        await perform("editMessage", ["ref": ref])
    }

    /// Deletes a message after a short undo window. The message is hidden meanwhile and deleted
    /// for real through SillyTavern when the window ends; nothing is faked or kept by the app. The page
    /// deletes that very message or none: if it changed or is gone by then, it shows again with a notice.
    func deleteWithUndo(ref: Int) async {
        await commitPendingDelete()
        do {
            try await bridge.run("startDelete", ["ref": ref])
        } catch {
            notice = error.localizedDescription
            return
        }
        pendingDelete = PendingDelete(ref: ref)
        deleteCommit = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            await self?.commitPendingDelete()
        }
    }

    func undoDelete() async {
        guard pendingDelete != nil else { return }
        deleteCommit?.cancel()
        pendingDelete = nil
        await perform("cancelDelete")
    }

    private func commitPendingDelete() async {
        guard let pending = pendingDelete else { return }
        deleteCommit?.cancel()
        pendingDelete = nil
        await perform("finishDelete", ["ref": pending.ref])
    }

    func setFavourite(_ avatar: String, _ fav: Bool) async {
        await perform("setFavourite", ["avatar": avatar, "fav": fav])
        await refreshSnapshot()
    }

    /// Switches the persona. With a chat, SillyTavern's auto-lock setting may also lock it to that chat.
    func setPersona(_ avatar: String, in thread: STThread? = nil) async {
        var args: [String: Any] = ["avatar": avatar]
        if let thread { args["thread"] = thread.arguments }
        await perform("setPersona", args)
    }

    /// Locks the persona in use, or unlocks it. A chat and its character or group need the open chat.
    func setPersonaLock(_ lock: PersonaLock, _ on: Bool, for persona: STPersona, in thread: STThread? = nil) async {
        var args: [String: Any] = ["avatar": persona.avatar, "type": lock.rawValue, "on": on]
        if lock != .byDefault {
            guard let thread else { return }
            args["thread"] = thread.arguments
        }
        await perform("setPersonaLock", args)
    }

    /// Answers SillyTavern's question with one of the connected personas, or with none of them.
    func answerPersonaAsk(_ persona: STPersona?, remember: Bool = false) async {
        guard personaAsk != nil else { return }
        personaAsk = nil
        var args: [String: Any] = ["remember": remember]
        if let persona { args["avatar"] = persona.avatar }
        await perform("answerPersona", args)
    }

    func setConnectionProfile(_ id: String) async {
        await perform("setConnectionProfile", ["id": id])
        await refreshAIConfig()
    }

    func setPreset(_ name: String) async {
        await perform("setPreset", ["name": name])
        await refreshAIConfig()
    }

    func setReasoningEffort(_ value: String) async {
        await perform("setReasoningEffort", ["value": value])
        await refreshAIConfig()
    }

    func setTemperature(_ value: Double) async {
        await perform("setTemperature", ["value": value])
    }

    /// SillyTavern's own "Auto-scroll chat" setting, shown in the app's Reading settings.
    func setAutoScroll(_ value: Bool) async {
        await perform("setAutoScroll", ["value": value])
        await refreshSnapshot()
    }

    func renameChat(_ name: String) async {
        guard let thread = chat.thread else { return }
        do {
            let state = try await bridge.call("renameChat", ["name": name, "thread": thread.arguments], as: STChatState.self)
            apply(chat: state)
            // The draft goes with the chat to its new name.
            if let renamed = state.thread, renamed.subject == thread.subject, let draft = drafts.removeValue(forKey: thread) {
                drafts[renamed] = draft
            }
        } catch {
            notice = error.localizedDescription
        }
    }

    func deleteChat(of subject: STSubject, fileName: String) async {
        var args = Self.arguments(for: subject)
        args["chat"] = fileName
        await perform("deleteChat", args)
        await refreshRecentChats()
    }

    /// Shows the system find bar for the open transcript.
    func findInChat() {
        webView.findInteraction?.presentFindNavigator(showingReplace: false)
    }

    /// Opens full SillyTavern, optionally at one of its panels.
    func openFull(panel: String? = nil) {
        setPresentation(.full, panel: panel)
    }

    /// The way on when the app's own screens can't start: the server's page as it is.
    func openFullOnly() {
        guard case .failed(let failure) = phase, failure.leavesThePageUsable else { return }
        phase = .fullOnly
        // If the app's start gets through after all, the user stays where they are and can go back to the app.
        presentation = .full
    }

    func closeFull() {
        setPresentation(.companion)
    }

    // MARK: Basic auth

    fileprivate func handleBasicAuth(_ challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        let space = challenge.protectionSpace
        if challenge.previousFailureCount == 0, let saved = credentials.basicAuth(for: profile.id), saved.answers(space, of: profile.url) {
            return (.useCredential, URLCredential(user: saved.user, password: saved.password, persistence: .forSession))
        }
        let credential: URLCredential? = await withCheckedContinuation { continuation in
            basicAuthRequest = BasicAuthRequest(
                realm: space.realm,
                host: space.host,
                failedBefore: challenge.previousFailureCount > 0,
                answer: { continuation.resume(returning: $0) }
            )
        }
        guard let credential, let user = credential.user, let password = credential.password else {
            return (.cancelAuthenticationChallenge, nil)
        }
        let saved = BasicAuthCredential(user: user, password: password, realm: space.realm)
        credentials.saveBasicAuth(saved, for: profile.id)
        images.basicAuth = saved
        return (.useCredential, credential)
    }

    func answerBasicAuth(user: String?, password: String?) {
        guard let request = basicAuthRequest else { return }
        basicAuthRequest = nil
        if let user, let password {
            request.answer(URLCredential(user: user, password: password, persistence: .forSession))
        } else {
            request.answer(nil)
        }
    }
}

enum SwipeDirection: String, Sendable {
    case left
    case right
}

enum MessageAction: String, CaseIterable, Sendable {
    case branch, checkpoint, hide, unhide, openInSillyTavern
}

// MARK: - Navigation

extension STRuntime: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url else { return .cancel }
        let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? false
        let isWeb = url.scheme == "http" || url.scheme == "https"
        let userTapped = navigationAction.navigationType == .linkActivated
        if isWeb, isMainFrame, userTapped, !ServerAddress.sameOrigin(url, profile.url) {
            // A tapped link off the server opens in Safari. Redirects still load, so sign-in
            // proxies in front of SillyTavern keep working; the bridge only talks to the server's origin.
            await Self.openExternally(url)
            return .cancel
        }
        if isWeb || url.scheme == "about" || url.scheme == "blob" || url.scheme == "data" {
            return .allow
        }
        // Other schemes never load in the page; a tapped mail link may leave the app.
        if userTapped { await Self.openExternally(url) }
        return .cancel
    }

    /// Hands a link to the system, for the few schemes a chat link legitimately uses.
    /// Anything else, such as another app's URL scheme, stays closed.
    static func openExternally(_ url: URL) async {
        guard ["http", "https", "mailto"].contains(url.scheme?.lowercased() ?? "") else { return }
        await UIApplication.shared.open(url)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        guard navigationResponse.isForMainFrame, let http = navigationResponse.response as? HTTPURLResponse else { return .allow }
        if http.statusCode == 403 {
            phase = .failed(.refused)
            readyTimeout?.cancel()
            return .cancel
        }
        if http.statusCode >= 500, snapshot != nil {
            // A server restarting behind a proxy answers 502 or 503 for a moment. Keep the session.
            pageNeedsLoad = true
            goOffline()
            return .cancel
        }
        if http.statusCode >= 500 {
            phase = .failed(.notSillyTavern("The server answered with error \(http.statusCode)."))
            readyTimeout?.cancel()
            return .cancel
        }
        return .allow
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        pendingNavigation = navigation
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        pendingNavigation = nil
        pageIsReady = false
        popup = nil
        panel = nil
        guard phase == .ready else { return }
        // SillyTavern loaded itself again, as some of its settings do. The same chat opens once it is back.
        rememberOpenChat()
        phase = .reconnecting
        armReadyTimeout()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let url = webView.url, ["http", "https"].contains(url.scheme) else { return }
        // SillyTavern's own sign-in page, or that of a proxy in front of the server.
        if url.path().hasSuffix("/login") || !ServerAddress.sameOrigin(url, profile.url) {
            phase = .signIn
            readyTimeout?.cancel()
        } else if phase == .signIn {
            // Signed in: SillyTavern itself is loading now.
            phase = .loading
            armReadyTimeout()
        }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        // The document on screen stays; only a newer load may already be under way.
        if navigation == pendingNavigation { pendingNavigation = nil }
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain, nsError.code == NSURLErrorCancelled { return }
        if case .failed = phase { return }
        if snapshot != nil {
            pageNeedsLoad = true
            goOffline()
            return
        }
        readyTimeout?.cancel()
        phase = .failed(.unreachable(error.localizedDescription))
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain, nsError.code == NSURLErrorCancelled { return }
        notice = error.localizedDescription
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        // iOS may end the page's process while the app is in the background. Bring the same session back,
        // with the chat that was open.
        pageIsReady = false
        popup = nil
        panel = nil
        pendingNavigation = nil
        pageNeedsLoad = true
        reconnect()
    }

    func webView(_ webView: WKWebView, respondTo challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        switch challenge.protectionSpace.authenticationMethod {
        case NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodHTTPDigest:
            // Only this server's own question. The same host on another port or over plain HTTP is someone else.
            guard ServerOrigin(challenge.protectionSpace) == origin else { return (.performDefaultHandling, nil) }
            return await handleBasicAuth(challenge)
        default:
            return (.performDefaultHandling, nil)
        }
    }
}

// MARK: - Page UI (dialogs, new windows)

extension STRuntime: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            Task { await Self.openExternally(url) }
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async {
        await PageDialogs.alert(message)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async -> Bool {
        await PageDialogs.confirm(message)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo) async -> String? {
        await PageDialogs.prompt(prompt, defaultText: defaultText)
    }
}

// MARK: - Script messages

/// Holds the runtime weakly, because the content controller retains its handlers.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    private weak var runtime: STRuntime?

    init(_ runtime: STRuntime) {
        self.runtime = runtime
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        MainActor.assumeIsolated {
            guard let runtime else { return }
            // Only the server's own top-level page may talk to the app; never iframes or other origins.
            let sender = message.frameInfo.securityOrigin
            guard message.frameInfo.isMainFrame,
                  ServerOrigin(scheme: sender.protocol, host: sender.host, port: sender.port) == ServerOrigin(runtime.profile.url)
            else { return }
            runtime.receive(message.body)
        }
    }
}
