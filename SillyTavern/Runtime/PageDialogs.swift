import UIKit

/// Native presentations of the page's `alert`, `confirm` and `prompt`, which WKWebView leaves to the app.
@MainActor
enum PageDialogs {
    static func alert(_ message: String) async {
        await withCheckedContinuation { continuation in
            let controller = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            controller.addAction(UIAlertAction(title: "OK", style: .default) { _ in continuation.resume() })
            guard present(controller) else { continuation.resume(); return }
        }
    }

    static func confirm(_ message: String) async -> Bool {
        await withCheckedContinuation { continuation in
            let controller = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            controller.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in continuation.resume(returning: false) })
            controller.addAction(UIAlertAction(title: "OK", style: .default) { _ in continuation.resume(returning: true) })
            guard present(controller) else { continuation.resume(returning: false); return }
        }
    }

    static func prompt(_ message: String, defaultText: String?) async -> String? {
        await withCheckedContinuation { continuation in
            let controller = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            controller.addTextField { $0.text = defaultText }
            controller.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in continuation.resume(returning: nil) })
            controller.addAction(UIAlertAction(title: "OK", style: .default) { [weak controller] _ in
                continuation.resume(returning: controller?.textFields?.first?.text ?? "")
            })
            guard present(controller) else { continuation.resume(returning: nil); return }
        }
    }

    private static func present(_ controller: UIViewController) -> Bool {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive } ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        guard var top = scene?.keyWindow?.rootViewController else { return false }
        while let presented = top.presentedViewController { top = presented }
        top.present(controller, animated: true)
        return true
    }
}
