import Foundation
import WebKit

/// The adapter the app injects into the SillyTavern page: `companion.js` (the bridge) and
/// `companion.css` (companion presentation). Both ship in the app bundle.
enum CompanionScripts {
    static let handlerName = "stCompanion"

    static func userScripts() -> [WKUserScript] {
        var scripts: [WKUserScript] = []
        if let css = resource("companion", "css") {
            let literal = jsStringLiteral(css)
            let source = """
            (() => {
              const style = document.createElement('style');
              style.id = 'st-companion-style';
              style.textContent = \(literal);
              (document.head || document.documentElement).appendChild(style);
            })();
            """
            scripts.append(WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page))
        }
        if let js = resource("companion", "js") {
            scripts.append(WKUserScript(source: js, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: .page))
        }
        return scripts
    }

    private static func resource(_ name: String, _ ext: String) -> String? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    /// A JavaScript string literal for arbitrary text, via JSON encoding.
    static func jsStringLiteral(_ text: String) -> String {
        guard let data = try? JSONEncoder().encode(text), let literal = String(data: data, encoding: .utf8) else { return "''" }
        return literal
    }
}
