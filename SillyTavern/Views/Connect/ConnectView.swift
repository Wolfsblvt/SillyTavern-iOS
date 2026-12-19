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
                Text("Connect to SillyTavern").font(palette.font(.title))
                Text("Enter the address of your SillyTavern server.")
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

                Button("Find the address") { showHelp.toggle() }
                    .font(palette.font(.body))
                    .foregroundStyle(palette.accent)
                if showHelp {
                    Text("The address shown in the browser when SillyTavern is open, for example http://192.168.0.24:8000. This device must be able to reach it through the same Wi-Fi, a VPN or a tunnel.")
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
            case .empty: "Enter a server address."
            case .unsupportedScheme: "The address must start with http:// or https://."
            case .containsCredentials: "Remove the user name and password from the address. They are requested when connecting."
            case .invalid: "Invalid server address."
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
            Text(runtime.profile.url.host() ?? runtime.profile.name)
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
        case .unreachable: "Could not connect"
        case .refused: "Access denied"
        case .notSillyTavern: "Not a SillyTavern server"
        case .adapterTimeout: "SillyTavern did not start"
        case .adapterFailed: "Could not load the app interface"
        case .outdated: "SillyTavern is outdated"
        }
    }

    private func message(host: String) -> String {
        switch failure {
        case .unreachable(let detail):
            "No response from \(host). Check that SillyTavern is running and that this device can reach it through the same Wi-Fi, a VPN or a tunnel.\n\n\(detail)"
        case .refused:
            "This device is not on the whitelist of \(host). Add its IP address to the whitelist in config.yaml."
        case .notSillyTavern(let detail):
            "\(host) did not respond as a SillyTavern server. \(detail)"
        case .adapterTimeout:
            "SillyTavern at \(host) did not finish loading. An extension or a lost connection can cause this."
        case .adapterFailed(let detail):
            "An error occurred while loading SillyTavern at \(host). An extension can cause this.\n\n\(detail)"
        case .outdated(let version, let missing):
            "\(host) runs SillyTavern \(version ?? "(unknown version)"). Update SillyTavern to use the app interface.\n\nMissing: \(missing.joined(separator: ", "))"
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
