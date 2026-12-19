import Foundation

/// Waits for replies while the app is suspended.
///
/// When the user leaves the app in the middle of a reply, the server finishes it. The app hands iOS a download
/// that the server answers once the reply is there. iOS keeps it open on its own and wakes the app at the end.
/// So the app can say that a reply is ready without a push service between the user and their server.
final class ReplyWaiter: NSObject, URLSessionDownloadDelegate {
    @MainActor static let shared = ReplyWaiter()

    private static let identifier = "com.wolfsblvt.sillytavern.replies"
    /// As long as the server keeps a reply going without the page.
    private static let patience: TimeInterval = 30 * 60

    @MainActor var onEnd: ((ReplyTicket, ReplyOutcome) -> Void)?
    /// Lets the page take a reply over, for as long as the user is away.
    @MainActor var onAnswer: (() -> Void)?
    /// Tells iOS that the app has dealt with what it was woken for.
    @MainActor var onEventsHandled: (() -> Void)?

    /// Requests under way, by reply.
    @MainActor private var tasks: [String: URLSessionDownloadTask] = [:]

    @MainActor private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.background(withIdentifier: Self.identifier)
        configuration.isDiscretionary = false
        configuration.sessionSendsLaunchEvents = true
        // A reply can stay quiet until it is complete.
        configuration.timeoutIntervalForRequest = Self.patience
        configuration.timeoutIntervalForResource = Self.patience
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        return URLSession(configuration: configuration, delegate: self, delegateQueue: .main)
    }()

    /// Takes over what iOS finished while the app wasn't running.
    @MainActor func resume() { _ = session }

    @MainActor func wait(for requests: [ReplyRequest]) {
        for item in requests where tasks[item.ticket.replyId] == nil {
            let task = session.downloadTask(with: item.request)
            task.taskDescription = item.ticket.encoded
            tasks[item.ticket.replyId] = task
            task.resume()
        }
    }

    /// The user is back, and the page tells about its replies itself.
    @MainActor func stop() {
        tasks.values.forEach { $0.cancel() }
        tasks = [:]
        onAnswer = nil
    }

    // The session calls its delegate on the main queue.

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let ticket = ReplyTicket(encoded: downloadTask.taskDescription),
              let response = downloadTask.response as? HTTPURLResponse else { return }
        // The file is gone once this returns.
        let body = (try? Data(contentsOf: location, options: .mappedIfSafe)) ?? Data()
        let isReply = response.value(forHTTPHeaderField: ReplyRequest.answerHeader) == ticket.replyId
        guard let outcome = ReplyOutcome(status: response.statusCode, isReply: isReply, body: body) else { return }
        MainActor.assumeIsolated {
            onEnd?(ticket, outcome)
            onAnswer?()
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        // A lost connection says nothing about the reply, so it isn't reported as a failure.
        guard let ticket = ReplyTicket(encoded: task.taskDescription) else { return }
        let finished = task.taskIdentifier
        MainActor.assumeIsolated {
            if tasks[ticket.replyId]?.taskIdentifier == finished { tasks[ticket.replyId] = nil }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        guard let ticket = ReplyTicket(encoded: task.taskDescription), let server = task.originalRequest?.url else {
            return (.performDefaultHandling, nil)
        }
        let delegate = ImageRequestDelegate(server: server, credential: CredentialStore().basicAuth(for: ticket.server))
        return await delegate.urlSession(session, task: task, didReceive: challenge)
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        MainActor.assumeIsolated {
            onEventsHandled?()
            onEventsHandled = nil
        }
    }
}
