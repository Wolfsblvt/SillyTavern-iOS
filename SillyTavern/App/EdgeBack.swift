import UIKit

/// "Left edge goes back" (Settings → Gestures).
///
/// The app draws its own SillyTavern-style headers and hides the system navigation bar, which
/// normally also turns off the system's edge-swipe back. This keeps the edge gesture working,
/// and lets the setting turn it off.
@MainActor
enum EdgeBack {
    static var enabled = true
}

extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === interactivePopGestureRecognizer else { return true }
        return MainActor.assumeIsolated { EdgeBack.enabled } && viewControllers.count > 1
    }
}
