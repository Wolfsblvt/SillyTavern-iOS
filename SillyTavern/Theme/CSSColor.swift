import SwiftUI

/// A colour as SillyTavern stores it in its power-user settings: `rgba(…)`, `rgb(…)` or `#hex`.
struct CSSColor: Equatable, Hashable, Sendable {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double

    init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    /// Parses the colour formats SillyTavern's colour pickers write. Returns nil for anything else.
    init?(css: String) {
        let text = css.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if text.hasPrefix("#") {
            guard let parsed = Self.parseHex(String(text.dropFirst())) else { return nil }
            self = parsed
        } else if text.hasPrefix("rgb") {
            guard let parsed = Self.parseFunctional(text) else { return nil }
            self = parsed
        } else {
            return nil
        }
    }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    /// The same colour fully opaque, for text drawn on a tinted surface.
    var opaque: CSSColor {
        CSSColor(red: red, green: green, blue: blue, alpha: 1)
    }

    /// Relative luminance (WCAG), used to decide whether a surface reads as dark.
    var luminance: Double {
        func channel(_ value: Double) -> Double {
            value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }

    private static func parseHex(_ hex: String) -> CSSColor? {
        let digits: String
        switch hex.count {
        case 3, 4: digits = hex.map { "\($0)\($0)" }.joined()
        case 6, 8: digits = hex
        default: return nil
        }
        guard let value = UInt64(digits, radix: 16) else { return nil }
        let hasAlpha = digits.count == 8
        let shift: UInt64 = hasAlpha ? 8 : 0
        let red = Double((value >> (16 + shift)) & 0xFF) / 255
        let green = Double((value >> (8 + shift)) & 0xFF) / 255
        let blue = Double((value >> shift) & 0xFF) / 255
        let alpha = hasAlpha ? Double(value & 0xFF) / 255 : 1
        return CSSColor(red: red, green: green, blue: blue, alpha: alpha)
    }

    private static func parseFunctional(_ text: String) -> CSSColor? {
        guard let open = text.firstIndex(of: "("), let close = text.lastIndex(of: ")"), open < close else { return nil }
        let inner = text[text.index(after: open)..<close]
        let parts = inner
            .replacingOccurrences(of: "/", with: " ")
            .split(whereSeparator: { $0 == "," || $0 == " " })
            .map(String.init)
        guard parts.count == 3 || parts.count == 4 else { return nil }
        func component(_ raw: String) -> Double? {
            if raw.hasSuffix("%") {
                return Double(raw.dropLast()).map { $0 / 100 }
            }
            return Double(raw).map { $0 / 255 }
        }
        guard let red = component(parts[0]), let green = component(parts[1]), let blue = component(parts[2]) else { return nil }
        var alpha = 1.0
        if parts.count == 4 {
            let raw = parts[3]
            if raw.hasSuffix("%") {
                guard let value = Double(raw.dropLast()) else { return nil }
                alpha = value / 100
            } else {
                guard let value = Double(raw) else { return nil }
                alpha = value
            }
        }
        func clamp(_ value: Double) -> Double { min(max(value, 0), 1) }
        return CSSColor(red: clamp(red), green: clamp(green), blue: clamp(blue), alpha: clamp(alpha))
    }
}
