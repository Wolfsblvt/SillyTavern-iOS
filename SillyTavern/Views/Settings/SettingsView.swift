import SwiftUI
import UIKit

/// The app's settings. Everything else lives in SillyTavern and is one tap away.
struct SettingsView: View {
    @Environment(Navigator.self) private var navigator

    var body: some View {
        NavigationStack {
            SettingsPage()
                .navigationDestination(for: String.self) { page in
                    if page == "server" { ServerPage() }
                    if page == "persona" { PersonaSettingsPage() }
                }
        }
        .environment(\.closeSheet, { navigator.showSettings = false })
        .presentationDetents([.large])
    }
}

private struct SettingsPage: View {
    @Environment(STRuntime.self) private var runtime
    @Environment(AppSettings.self) private var settings
    @Environment(\.palette) private var palette

    var body: some View {
        @Bindable var settings = settings
        PaletteSheet(title: "Settings") {
            RowGroup(title: "Persona") {
                NavigationLink(value: "persona") { PersonaSummary(subject: nil) }
                    .buttonStyle(.plain)
            }

            RowGroup(title: "Appearance") {
                SegmentRow(title: "Look", selection: $settings.look, options: [(.sillyTavern, "SillyTavern theme"), (.system, "iOS")])
                if settings.look == .sillyTavern {
                    SillyTavernRow(title: "Theme", systemImage: "paintpalette", panel: "User Settings")
                    SillyTavernRow(title: "Chat Style · \(chatStyle)", systemImage: "text.bubble", panel: "User Settings")
                } else {
                    SegmentRow(title: "Theme", selection: $settings.themeMode, options: [(.system, "System"), (.light, "Light"), (.dark, "Dark")])
                }
                SillyTavernRow(title: "Avatar Style · \(avatarStyle)", systemImage: "person.crop.square", panel: "User Settings")
                SegmentRow(title: "Character stage", selection: $settings.stage, options: [(.onDemand, "On demand"), (.always, "Always")])
                ToggleRow(title: "Show avatar and name on every message", subtitle: "Always on in groups", isOn: $settings.avatarsOnEveryMessage)
                HStack(spacing: 12) {
                    Image(systemName: "textformat.size").frame(width: 24).foregroundStyle(palette.secondary)
                    RowText(title: "Text size", subtitle: "Uses the iOS text size")
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
            }

            RowGroup(title: "Reading") {
                ToggleRow(title: "Color quoted text", isOn: $settings.colourQuotes)
                ToggleRow(
                    title: "Auto-scroll Chat",
                    isOn: Binding(
                        get: { runtime.snapshot?.autoScroll ?? true },
                        set: { value in Task { await runtime.setAutoScroll(value) } }
                    )
                )
            }

            RowGroup(title: "Gestures") {
                ToggleRow(title: "Swipe from the left edge to go back", isOn: $settings.edgeBack)
                ToggleRow(title: "Drag the last reply to swipe", isOn: $settings.dragToSwipe)
            }

            RowGroup(title: "Server") {
                NavigationLink(value: "server") {
                    HStack(spacing: 12) {
                        Image(systemName: "server.rack").frame(width: 24).foregroundStyle(palette.secondary)
                        RowText(title: runtime.profile.name, subtitle: "\(statusText) · \(runtime.profile.url.host() ?? "")")
                        Image(systemName: "chevron.right").foregroundStyle(palette.tertiary)
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            NotificationRows()

            RowGroup(title: "SillyTavern") {
                SillyTavernRow(title: "Open full SillyTavern", systemImage: "globe", panel: nil)
                SillyTavernRow(title: "User Settings", systemImage: "gearshape", panel: "User Settings")
                SillyTavernRow(title: "Extensions", systemImage: "square.grid.2x2", panel: "Extensions")
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var statusText: String {
        switch runtime.phase {
        case .ready: "Connected"
        case .reconnecting, .loading: "Reconnecting"
        default: "Not connected"
        }
    }

    private var chatStyle: String {
        switch runtime.theme.chatDisplay {
        case .flat: "Flat"
        case .bubbles: "Bubbles"
        case .document: "Document"
        }
    }

    private var avatarStyle: String {
        switch runtime.theme.avatarShape {
        case .circle: "Circle"
        case .rectangle: "Rectangle"
        case .square: "Square"
        case .rounded: "Rounded"
        }
    }
}

private struct NotificationRows: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.openURL) private var openURL
    private let notifications = ReplyNotifications.shared

    var body: some View {
        @Bindable var settings = settings
        RowGroup(title: "Notifications") {
            ToggleRow(title: "Reply or image finished", subtitle: "While the app is in the background", isOn: $settings.notifyReplies)
            ToggleRow(title: "Generation failed", subtitle: "While the app is in the background", isOn: $settings.notifyFailures)
            if wanted && notifications.permission == .denied {
                RowButton(title: "Enable in iOS Settings", systemImage: "bell.slash", tinted: true) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
            } else if wanted && notifications.permission == .notDetermined {
                RowButton(title: "Allow notifications", systemImage: "bell", tinted: true) {
                    Task { await notifications.askForPermission() }
                }
            }
        }
        .task { await notifications.refreshPermission() }
    }

    private var wanted: Bool { settings.notifyReplies || settings.notifyFailures }
}

private struct PersonaSettingsPage: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        PersonaPage(subject: nil, back: { dismiss() })
            .toolbar(.hidden, for: .navigationBar)
    }
}

private struct ServerPage: View {
    @Environment(STRuntime.self) private var runtime
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Environment(\.closeSheet) private var closeSheet
    @State private var confirmSignOut = false

    var body: some View {
        PaletteSheet(title: "Server", back: { dismiss() }) {
            RowGroup {
                HStack(spacing: 12) {
                    Circle().fill(statusColour).frame(width: 10, height: 10).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(runtime.profile.name).font(palette.font(.body))
                        Text(runtime.profile.url.absoluteString).font(palette.font(.meta)).foregroundStyle(palette.secondary)
                        Text(status).font(palette.font(.meta)).foregroundStyle(palette.secondary)
                    }
                    Spacer()
                }
                .padding(16)
                .accessibilityElement(children: .combine)
                RowButton(title: "Reconnect", systemImage: "arrow.clockwise", tinted: true) {
                    runtime.reconnect()
                }
                RowButton(title: "Sign out", systemImage: "person.crop.circle.badge.xmark") {
                    confirmSignOut = true
                }
            }

            RowGroup(title: "Saved servers") {
                ForEach(model.servers.servers) { server in
                    ChoiceRow(title: server.name, subtitle: server.url.absoluteString, selected: server.id == runtime.profile.id) {
                        guard server.id != runtime.profile.id else { return }
                        closeSheet?()
                        model.switchTo(server)
                    }
                }
                RowButton(title: "Add server", systemImage: "plus", tinted: true) {
                    closeSheet?()
                    model.leaveServer()
                }
            }

            FinePrint(text: "The address and session are stored on this device.")
        }
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog("Sign out of \(runtime.profile.name)?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) {
                closeSheet?()
                Task { await model.signOut() }
            }
        } message: {
            Text("The session and password stored on this device will be deleted.")
        }
    }

    private var statusColour: Color {
        switch runtime.phase {
        case .ready: .green
        case .reconnecting, .loading: .orange
        default: palette.danger
        }
    }

    private var status: String {
        switch runtime.phase {
        case .ready: "Connected · SillyTavern \(runtime.snapshot?.version ?? "")"
        case .reconnecting, .loading: "Reconnecting…"
        default: "Not connected"
        }
    }
}
