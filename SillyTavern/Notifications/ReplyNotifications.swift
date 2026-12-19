import Foundation
import Observation
import UIKit
import UserNotifications

/// "The reply is ready": tells about replies that finished while the user was away from the app.
@MainActor
@Observable
final class ReplyNotifications {
    static let shared = ReplyNotifications()

    private(set) var permission: UNAuthorizationStatus = .notDetermined
    /// The notification the user tapped, until the app has opened its chat.
    var tapped: ReplyTicket?

    private nonisolated static let ticketKey = "reply"
    @ObservationIgnored private let center = UNUserNotificationCenter.current()

    func refreshPermission() async {
        permission = await center.notificationSettings().authorizationStatus
    }

    /// Asks once. After that, only iOS Settings can change the answer.
    func askForPermission() async {
        await refreshPermission()
        guard permission == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
        await refreshPermission()
    }

    func announce(_ ticket: ReplyTicket, _ outcome: ReplyOutcome) {
        // In the app, the chat itself shows it.
        guard UIApplication.shared.applicationState != .active, let content = Self.content(for: ticket, outcome) else { return }
        center.add(UNNotificationRequest(identifier: ticket.replyId, content: content, trigger: nil), withCompletionHandler: nil)
    }

    func clear() {
        center.removeAllDeliveredNotifications()
    }

    /// The words never include the reply or what a picture shows, as a locked phone shows them to everyone.
    static func content(for ticket: ReplyTicket, _ outcome: ReplyOutcome) -> UNMutableNotificationContent? {
        guard outcome == .ready ? ticket.announcesReply : ticket.announcesFailure else { return nil }
        let content = UNMutableNotificationContent()
        content.title = ticket.speaker
        if let group = ticket.group { content.subtitle = group }
        content.body = switch (outcome, ticket.isPicture) {
        case (.ready, false): "The reply is ready."
        case (.failed, false): "The reply couldn’t be generated."
        case (.ready, true): "The picture is ready."
        case (.failed, true): "The picture couldn’t be generated."
        }
        content.sound = .default
        content.threadIdentifier = ticket.subject?.key ?? ""
        if let encoded = ticket.encoded { content.userInfo = [ticketKey: encoded] }
        return content
    }

    nonisolated static func ticket(in content: UNNotificationContent) -> ReplyTicket? {
        ReplyTicket(encoded: content.userInfo[ticketKey] as? String)
    }
}

/// Receives what iOS tells only to the app's delegate: finished downloads and tapped notifications.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        if UserDefaults.standard.bool(forKey: "STExitInBackground") {
            NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 6) { exit(0) }
            }
        }
        ReplyWaiter.shared.onEnd = { ticket, outcome in
            ReplyNotifications.shared.announce(ticket, outcome)
            // In the app, the page tells about new messages itself.
            if outcome == .ready, let thread = ticket.thread, UIApplication.shared.applicationState != .active {
                UnreadReplies.shared.mark(thread, on: ticket.server)
            }
        }
        ReplyWaiter.shared.resume()
        return true
    }

    func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String, completionHandler: @escaping () -> Void) {
        ReplyWaiter.shared.onEventsHandled = completionHandler
        ReplyWaiter.shared.resume()
    }

    /// With a completion handler on purpose: the async form answers iOS away from the main thread, and UIKit ends
    /// the app for that when the tap brings it back from the background.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let ticket = ReplyNotifications.ticket(in: response.notification.request.content)
        DispatchQueue.main.async {
            ReplyNotifications.shared.tapped = ticket
            completionHandler()
        }
    }
}
