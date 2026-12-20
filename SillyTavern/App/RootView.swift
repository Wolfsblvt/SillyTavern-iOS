import SwiftUI

/// The app's top level: the connection screen until a server is connected, then the main screens.
struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var systemScheme
    private let notifications = ReplyNotifications.shared

    var body: some View {
        let palette = Palette(
            look: model.settings.look,
            theme: model.runtime?.theme ?? .fallback,
            mode: model.settings.themeMode,
            systemScheme: systemScheme
        )
        Group {
            if let runtime = model.runtime {
                ConnectedRoot(runtime: runtime, palette: palette)
                    .environment(runtime)
                    .environment(model.navigator)
                    .id(runtime.profile.id)
            } else {
                ConnectView()
            }
        }
        .environment(model.settings)
        .paletteStyled(palette)
        .onChange(of: notifications.tapped, initial: true) { _, ticket in
            guard let ticket else { return }
            notifications.tapped = nil
            model.open(ticket)
        }
        .onOpenURL { model.take(card: $0) }
        .onChange(of: model.canImportCards, initial: true) { _, ready in
            if ready { Task { await model.importOpenedCards() } }
        }
        .onChange(of: model.settings.edgeBack, initial: true) { _, enabled in
            EdgeBack.enabled = enabled
        }
    }
}

/// Everything shown while a server is selected, from its first load to sign-out.
private struct ConnectedRoot: View {
    let runtime: STRuntime
    let palette: Palette
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.scenePhase) private var scenePhase
    @ScaledMetric(relativeTo: .body) private var messageTextSize = Palette.TextStyle.message.size
    @State private var window: CGSize = .zero

    var body: some View {
        ZStack {
            // The retained page rests here, in the window and as large as in a chat, whenever no screen shows it.
            WebViewParking(placement: runtime.placement)
                .ignoresSafeArea(edges: .vertical)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            palette.background.ignoresSafeArea()
            content
        }
        .overlay(alignment: .top) {
            switch runtime.phase {
            case .reconnecting: ReconnectingBar(server: runtime.profile.name)
            case .offline: OfflineBar(server: runtime.profile.name) { Task { await runtime.checkConnection() } }
            default: EmptyView()
            }
        }
        .animation(.snappy, value: runtime.phase)
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                let missedReply = runtime.comeBack() && (model.settings.notifyReplies || model.settings.notifyFailures)
                // Coming back to the app: find out at once whether the server still answers.
                Task { await runtime.checkConnection() }
                // The moment it is clear what the question is about.
                if missedReply { Task { await ReplyNotifications.shared.askForPermission() } }
            case .inactive:
                // Before the app is in the background: iOS puts off what it is asked for from there.
                runtime.leave(notifyReplies: model.settings.notifyReplies, notifyFailures: model.settings.notifyFailures)
            case .background:
                runtime.enterBackground()
            @unknown default:
                break
            }
        }
        .overlay(alignment: .bottom) { toasts }
        .background { PopupHost(runtime: runtime, palette: palette, popup: runtime.popup).accessibilityHidden(true) }
        .fullScreenCover(isPresented: fullBinding) {
            FullSillyTavernView()
                .environment(runtime)
                .paletteStyled(palette)
        }
        .sheet(isPresented: Bindable(navigator).showSettings) {
            SettingsView()
                .environment(runtime)
                .environment(model)
                .environment(model.settings)
                .environment(navigator)
                .paletteStyled(palette)
        }
        .alert(
            "Sign in to \(runtime.basicAuthRequest?.host ?? "the server")",
            isPresented: basicAuthBinding,
            presenting: runtime.basicAuthRequest
        ) { _ in
            BasicAuthFields(runtime: runtime)
        } message: { request in
            Text(request.failedBefore ? "That user name or password didn't work. Try again." : "This SillyTavern server asks for a user name and password.")
        }
        .task(id: optionsKey) {
            runtime.pageOptions = model.settings.pageOptions(dark: palette.dark, textSize: messageTextSize)
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            let edges = proxy.safeAreaInsets
            return CGSize(width: proxy.size.width + edges.leading + edges.trailing, height: proxy.size.height + edges.top + edges.bottom)
        } action: { window = $0 }
        .onChange(of: layout, initial: true) { _, layout in
            if let layout { navigator.layout = layout }
        }
        .onChange(of: threadOnScreen, initial: true) { _, thread in
            runtime.threadOnScreen = thread
        }
        .onChange(of: OpenChat(subject: runtime.chat.subject, isSettled: runtime.isSettled)) { _, open in
            if open.isSettled { navigator.follow(open.subject) }
        }
    }

    /// Not known before the first measurement.
    private var layout: AppLayout? {
        window == .zero ? nil : AppLayout(window: window, isRegular: sizeClass == .regular)
    }

    /// Full SillyTavern shows whichever chat is open there.
    private var threadOnScreen: STThread? {
        guard scenePhase == .active else { return nil }
        if runtime.presentation == .full { return runtime.chat.thread }
        return navigator.openChatSubject.flatMap { runtime.openThread(of: $0) }
    }

    private struct OpenChat: Equatable {
        var subject: STSubject?
        var isSettled: Bool
    }

    @ViewBuilder private var content: some View {
        switch runtime.phase {
        case .ready, .reconnecting, .offline:
            MainView()
        case .loading:
            if runtime.snapshot != nil { MainView() } else { ConnectingView(runtime: runtime) }
        case .signIn, .setup, .fullOnly:
            PageStepView()
        case .failed(let failure):
            ConnectFailureView(failure: failure, runtime: runtime)
        }
    }

    @ViewBuilder private var toasts: some View {
        VStack(spacing: 8) {
            if runtime.pendingDelete != nil {
                Toast(text: "Message deleted", actionTitle: "Undo") {
                    Task { await runtime.undoDelete() }
                }
            }
            if let notice = runtime.notice {
                Toast(text: notice)
                    .task(id: notice) {
                        try? await Task.sleep(for: .seconds(4))
                        if runtime.notice == notice { runtime.notice = nil }
                    }
                    .onTapGesture { runtime.notice = nil }
            }
        }
        .padding(.bottom, 96)
        .animation(.snappy, value: runtime.pendingDelete)
        .animation(.snappy, value: runtime.notice)
    }

    private var fullBinding: Binding<Bool> {
        Binding(
            get: { runtime.presentation == .full && runtime.phase.showsSession },
            set: { if !$0 { runtime.closeFull() } }
        )
    }

    private var basicAuthBinding: Binding<Bool> {
        Binding(
            get: { runtime.basicAuthRequest != nil },
            set: { if !$0, runtime.basicAuthRequest != nil { runtime.answerBasicAuth(user: nil, password: nil) } }
        )
    }

    private var optionsKey: String {
        let s = model.settings
        return "\(s.look.rawValue)|\(palette.dark)|\(s.avatarsOnEveryMessage)|\(s.colourQuotes)|\(s.dragToSwipe)|\(messageTextSize)|\(runtime.phase == .ready)"
    }
}

/// The user name and password fields of the basic-auth prompt.
private struct BasicAuthFields: View {
    let runtime: STRuntime
    @State private var user = ""
    @State private var password = ""

    var body: some View {
        TextField("User name", text: $user)
            .textContentType(.username)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        SecureField("Password", text: $password)
            .textContentType(.password)
        Button("Sign In") { runtime.answerBasicAuth(user: user, password: password) }
        Button("Cancel", role: .cancel) { runtime.answerBasicAuth(user: nil, password: nil) }
    }
}

/// Phone: Chats and Library tabs, each a stack. Wide: the list beside a detail stack.
private struct MainView: View {
    @Environment(Navigator.self) private var navigator
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var navigator = navigator
        if navigator.wide {
            NavigationSplitView(columnVisibility: listVisibility) {
                ListPane()
                    .navigationSplitViewColumnWidth(min: 300, ideal: 320, max: 380)
                    .toolbar(.hidden, for: .navigationBar)
            } detail: {
                NavigationStack(path: $navigator.detailPath) {
                    EmptyDetail()
                        .navigationDestination(for: Route.self) { RouteView(route: $0) }
                }
            }
            .navigationSplitViewStyle(.balanced)
        } else {
            TabView(selection: $navigator.tab) {
                Tab("Chats", systemImage: "bubble.left.and.bubble.right", value: Navigator.Tab.chats) {
                    NavigationStack(path: $navigator.chatsPath) {
                        ListPane()
                            .navigationDestination(for: Route.self) { RouteView(route: $0) }
                    }
                }
                Tab("Library", systemImage: "books.vertical", value: Navigator.Tab.library) {
                    NavigationStack(path: $navigator.libraryPath) {
                        ListPane()
                            .navigationDestination(for: Route.self) { RouteView(route: $0) }
                    }
                }
            }
            // The tabs stay at the bottom where an iPad would put them at the top, over the list.
            .environment(\.horizontalSizeClass, .compact)
        }
    }

    /// The list can make room for the chat, but only for an open one.
    private var showsList: Bool {
        guard navigator.openChatSubject != nil else { return true }
        return navigator.layout == .columns ? settings.listColumn : settings.beside == .list
    }

    /// iOS lets the user swipe the list in and out as well.
    private var listVisibility: Binding<NavigationSplitViewVisibility> {
        Binding(
            get: { showsList ? .all : .detailOnly },
            set: { visibility in
                let shown = visibility != .detailOnly
                guard navigator.openChatSubject != nil, shown != showsList else { return }
                if navigator.layout == .columns {
                    settings.listColumn = shown
                } else {
                    settings.beside = shown ? .list : .nothing
                }
            }
        )
    }
}

/// The screen for a pushed route.
struct RouteView: View {
    let route: Route

    var body: some View {
        switch route {
        case .profile(let subject): ProfileView(subject: subject)
        case .chat(let subject): ConversationView(subject: subject)
        }
    }
}

/// The wide layout's detail column before a chat is picked.
private struct EmptyDetail: View {
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 8) {
            Text("Pick a chat").font(palette.font(.title))
            Text("Your conversations are on the left. The Library has everyone else.")
                .font(palette.font(.body))
                .foregroundStyle(palette.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
        .toolbar(.hidden, for: .navigationBar)
    }
}

/// Shown over what is already on screen while the connection comes back.
private struct ReconnectingBar: View {
    let server: String
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text("Reconnecting to \(server)…").font(palette.font(.meta).weight(.semibold)).lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .panel(radius: 20)
        .padding(.top, 4)
        .transition(.move(edge: .top).combined(with: .opacity))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// Shown over what is already on screen while the server can't be reached. The app keeps trying;
/// Retry asks at once.
private struct OfflineBar: View {
    let server: String
    let retry: () -> Void
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(palette.danger)
            Text("Can’t reach \(server). What’s on screen stays readable.")
                .font(palette.font(.meta).weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Button("Retry", action: retry)
                .font(palette.font(.meta).weight(.semibold))
                .foregroundStyle(palette.accent)
                .accessibilityIdentifier("retry-connection")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .panel(radius: 20)
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .transition(.move(edge: .top).combined(with: .opacity))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("offline")
    }
}
