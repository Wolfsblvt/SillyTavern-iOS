import SwiftUI
import UIKit
import WebKit

/// A place on screen that can show the one retained SillyTavern page.
///
/// There is exactly one `WKWebView` per connected server. Screens that show it (the transcript,
/// full SillyTavern) claim it through this container; when none does, it rests in the parking
/// container at the root, still in the window, so streaming and timers keep running.
final class WebViewContainer: UIView {
    fileprivate(set) var webView: WKWebView?
    /// The placement this container claimed from, so SwiftUI teardown can release it.
    fileprivate weak var placement: WebViewPlacement?

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        backgroundColor = .clear
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// A screen coming back on screen (another tab, a popped stack) takes the page back;
    /// one leaving the window hands it to whichever claimant is still visible.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard let placement else { return }
        MainActor.assumeIsolated {
            if window != nil {
                placement.claim(self)
            } else {
                placement.reevaluate()
            }
        }
    }

    fileprivate func adopt(_ view: WKWebView) {
        guard webView !== view || view.superview !== self else { return }
        addSubview(view)
        webView = view
        setNeedsLayout()
    }

    /// The page fills its container, but keeps its size while the container has none. SwiftUI passes through that
    /// when the device is turned, and the page would lay out the whole chat at no width and lose its place in it.
    override func layoutSubviews() {
        super.layoutSubviews()
        guard let webView, webView.superview === self, bounds.width > 0, bounds.height > 0, webView.frame != bounds else { return }
        webView.frame = bounds
    }

    fileprivate func forget() {
        webView = nil
    }
}

/// Decides which container shows the page. The most recent visible claim wins; releasing returns
/// the page to the previous visible claimant or to parking.
@MainActor
final class WebViewPlacement {
    private let webView: WKWebView
    private var parking: WebViewContainer?
    private var claims: [Weak] = []
    /// Called whenever the page may have moved to another place.
    var didPlace: (() -> Void)?

    /// A screen of the app shows the page, instead of it resting behind them.
    var isOnScreen: Bool { claims.contains { $0.container?.window != nil } }

    private struct Weak {
        weak var container: WebViewContainer?
    }

    init(webView: WKWebView) {
        self.webView = webView
    }

    func setParking(_ container: WebViewContainer) {
        parking = container
        place()
    }

    func claim(_ container: WebViewContainer) {
        claims.removeAll { $0.container == nil || $0.container === container }
        claims.append(Weak(container: container))
        container.placement = self
        place()
    }

    func release(_ container: WebViewContainer) {
        claims.removeAll { $0.container == nil || $0.container === container }
        container.forget()
        place()
    }

    func reevaluate() {
        claims.removeAll { $0.container == nil }
        place()
    }

    private func place() {
        // Off screen the page would be throttled, so with no visible claimant it rests in parking.
        let target = claims.last(where: { $0.container?.window != nil })?.container
            ?? parking
            ?? claims.last?.container
        target?.adopt(webView)
        didPlace?()
    }
}

/// Shows the retained page in this spot of the SwiftUI layout.
struct RetainedWebView: UIViewRepresentable {
    let placement: WebViewPlacement

    func makeUIView(context: Context) -> WebViewContainer {
        let container = WebViewContainer()
        placement.claim(container)
        return container
    }

    func updateUIView(_ container: WebViewContainer, context: Context) {}

    static func dismantleUIView(_ container: WebViewContainer, coordinator: ()) {
        MainActor.assumeIsolated {
            container.placement?.release(container)
        }
    }
}

/// The always-present resting place for the page, behind the native screens.
struct WebViewParking: UIViewRepresentable {
    let placement: WebViewPlacement

    func makeUIView(context: Context) -> WebViewContainer {
        let container = WebViewContainer()
        placement.setParking(container)
        return container
    }

    func updateUIView(_ container: WebViewContainer, context: Context) {}
}
