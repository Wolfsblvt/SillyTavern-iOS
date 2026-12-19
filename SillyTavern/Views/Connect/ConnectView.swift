import SwiftUI

/// Connecting: the server address, and the servers saved before.
struct ConnectView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette
    @State private var address = ""
    @State private var error: String?
    @State private var showHelp = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Image(systemName: "bubble.left.and.text.bubble.right")
                    .font(.system(size: 44, weight: .regular))
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)
                Text("Connect to your SillyTavern").font(palette.font(.title))
                Text("Enter the address you open SillyTavern at. The app shows your own server. Your chats and settings stay there.")
                    .font(palette.font(.body))
                    .foregroundStyle(palette.secondary)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Server address").font(palette.font(.meta).weight(.semibold)).foregroundStyle(palette.secondary)
                    TextField("https://tavern.example.net", text: $address)
                        .font(palette.font(.body))
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.go)
                        .onSubmit(connect)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 48)
                        .panel(radius: palette.fieldRadius)
                        .accessibilityIdentifier("server-address")
                    if let error {
                        Text(error).font(palette.font(.meta)).foregroundStyle(palette.danger)
                    }
                }

                Button("Connect", action: connect)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(address.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("connect")

                if !model.servers.servers.isEmpty {
                    RowGroup(title: "Recent") {
                        ForEach(model.servers.servers) { server in
                            RowButton(title: server.name, subtitle: server.url.absoluteString, systemImage: "server.rack") {
                                model.switchTo(server)
                            } trailing: {
                                Image(systemName: "chevron.right").foregroundStyle(palette.tertiary)
                            }
                            .contextMenu {
                                Button("Remove", systemImage: "trash", role: .destructive) {
                                    model.forget(server)
                                }
                            }
                        }
                    }
                }

                Button("Where do I find the address?") { showHelp.toggle() }
                    .font(palette.font(.body))
                    .foregroundStyle(palette.accent)
                if showHelp {
                    Text("It's the address in your browser when SillyTavern is open, for example http://192.168.0.24:8000. This device has to reach it: the same Wi-Fi, a VPN, or a tunnel.")
                        .font(palette.font(.meta))
                        .foregroundStyle(palette.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(palette.background.ignoresSafeArea())
    }

    private func connect() {
        do throws(ServerAddressError) {
            let url = try ServerAddress.normalize(address)
            error = nil
            model.connect(to: url)
        } catch {
            self.error = switch error {
            case .empty: "Enter the address of your SillyTavern server."
            case .unsupportedScheme: "The address has to start with http:// or https://."
            case .containsCredentials: "Leave the user name and password out of the address. The app asks for them when it connects."
            case .invalid: "That doesn't look like a server address."
            }
        }
    }
}

/// Progress while the server's page loads and SillyTavern starts.
struct ConnectingView: View {
    let runtime: STRuntime
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 18) {
            ProgressView().controlSize(.large)
            Text("Connecting").font(palette.font(.title))
            Text("Opening SillyTavern at \(runtime.profile.url.host() ?? runtime.profile.name)")
                .font(palette.font(.body))
                .foregroundStyle(palette.secondary)
                .multilineTextAlignment(.center)
            Button("Cancel") { model.leaveServer() }
                .font(palette.font(.body))
                .padding(.top, 8)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
    }
}

/// A failed connection, saying which kind of failure it is and what to do next.
struct ConnectFailureView: View {
    let failure: ConnectionFailure
    let runtime: STRuntime
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette

    var body: some View {
        let host = runtime.profile.url.host() ?? runtime.profile.name
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 40))
                .foregroundStyle(palette.danger)
                .accessibilityHidden(true)
            Text(title).font(palette.font(.title))
            Text(message(host: host))
                .font(palette.font(.body))
                .foregroundStyle(palette.secondary)
            Button("Try again") { runtime.reconnect() }
                .buttonStyle(PrimaryButtonStyle())
            if failure.leavesThePageUsable {
                Button("Open full SillyTavern") { runtime.openFullOnly() }
                    .font(palette.font(.body))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityIdentifier("open-full-only")
            }
            Button("Edit address") { model.leaveServer() }
                .font(palette.font(.body))
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .padding(24)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
    }

    private var symbol: String {
        switch failure {
        case .refused: "lock"
        case .outdated: "arrow.up.circle"
        default: "exclamationmark.triangle"
        }
    }

    private var title: String {
        switch failure {
        case .unreachable: "Can't reach the server"
        case .refused: "The server refused this device"
        case .notSillyTavern: "This doesn't look like SillyTavern"
        case .adapterTimeout: "SillyTavern didn't finish starting"
        case .adapterFailed: "The app's own screens couldn't start"
        case .outdated: "This SillyTavern is too old for the app"
        }
    }

    private func message(host: String) -> String {
        switch failure {
        case .unreachable(let detail):
            "Nothing answered at \(host). Check that SillyTavern is running and that this device can reach it: the same Wi-Fi, a VPN, or a tunnel.\n\n\(detail)"
        case .refused:
            "SillyTavern answered at \(host), but its whitelist doesn't include this device. Add this device's address to the whitelist in config.yaml, or turn on user accounts or basic authentication instead."
        case .notSillyTavern(let detail):
            "\(host) answered, but not as a SillyTavern server the app can open. \(detail)"
        case .adapterTimeout:
            "The page at \(host) loaded, but SillyTavern didn't report that it was ready. An extension may have stopped it starting, or the connection dropped. Full SillyTavern may still work."
        case .adapterFailed(let detail):
            "SillyTavern at \(host) is running, but the app stopped with an error while it connected to it. An extension may be in the way. Full SillyTavern still works here.\n\n\(detail)"
        case .outdated(let version, let missing):
            "\(host) runs SillyTavern \(version ?? "of an unknown version"). The app's own screens need a newer SillyTavern. Update the server and try again, or use full SillyTavern here until then.\n\nMissing: \(missing.joined(separator: ", "))"
        }
    }
}

/// What SillyTavern itself owns: its sign-in page for user accounts, its first-run setup, or all of it when the
/// app's own screens can't work with this server.
/// The live page is shown as it is, under a small bar.
struct PageStepView: View {
    @Environment(STRuntime.self) private var runtime
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette

    private var title: String {
        switch runtime.phase {
        case .setup: "Set up SillyTavern"
        case .fullOnly: "Full SillyTavern"
        default: "Sign in"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(runtime.phase == .fullOnly ? "Close" : "Cancel") { model.leaveServer() }
                    .frame(minHeight: 44)
                Spacer()
                Text(title)
                    .font(palette.font(.section))
                Spacer()
                Color.clear.frame(width: 56, height: 44)
            }
            .padding(.horizontal, 16)
            .bar(.top)
            RetainedWebView(placement: runtime.placement)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}
