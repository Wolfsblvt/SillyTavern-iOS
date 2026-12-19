import SwiftUI

/// SillyTavern's avatar shape setting (`power_user.avatar_style`).
enum AvatarShape: Int, Codable, Sendable, CaseIterable {
    case circle = 0
    case rectangle = 1
    case square = 2
    case rounded = 3

    /// Width over height. Rectangle is SillyTavern's tall portrait card.
    var aspectRatio: CGFloat { self == .rectangle ? 2.0 / 3.0 : 1 }

    func cornerRadius(forWidth width: CGFloat) -> CGFloat {
        switch self {
        case .circle: width / 2
        case .rectangle, .square: max(2, width * 0.06)
        case .rounded: width * 0.22
        }
    }
}

/// SillyTavern's chat style setting (`power_user.chat_display`).
enum ChatDisplay: Int, Codable, Sendable {
    case flat = 0
    case bubbles = 1
    case document = 2
}

/// The theme values the native shell draws with, read from the user's SillyTavern
/// (`SillyTavern.getContext().powerUserSettings`). See docs/design/implementation.md.
struct STTheme: Equatable, Sendable {
    var body: CSSColor
    var emphasis: CSSColor
    var underline: CSSColor
    var quote: CSSColor
    var blurTint: CSSColor
    var chatTint: CSSColor
    var userMessage: CSSColor
    var botMessage: CSSColor
    var shadow: CSSColor
    var border: CSSColor
    var shadowWidth: Double
    var blurStrength: Double
    var avatarShape: AvatarShape
    var chatDisplay: ChatDisplay
    var timestamps: Bool
    var messageIDs: Bool
    var timer: Bool

    /// SillyTavern's shipped "Dark V 1.0" defaults, used before the page reports the real theme.
    static let fallback = STTheme(
        body: CSSColor(red: 220 / 255, green: 220 / 255, blue: 210 / 255),
        emphasis: CSSColor(red: 145 / 255, green: 145 / 255, blue: 145 / 255),
        underline: CSSColor(red: 188 / 255, green: 231 / 255, blue: 207 / 255),
        quote: CSSColor(red: 225 / 255, green: 138 / 255, blue: 36 / 255),
        blurTint: CSSColor(red: 23 / 255, green: 23 / 255, blue: 23 / 255),
        chatTint: CSSColor(red: 23 / 255, green: 23 / 255, blue: 23 / 255),
        userMessage: CSSColor(red: 0, green: 0, blue: 0, alpha: 0.3),
        botMessage: CSSColor(red: 60 / 255, green: 60 / 255, blue: 60 / 255, alpha: 0.3),
        shadow: CSSColor(red: 0, green: 0, blue: 0),
        border: CSSColor(red: 0, green: 0, blue: 0, alpha: 0.5),
        shadowWidth: 2,
        blurStrength: 10,
        avatarShape: .circle,
        chatDisplay: .flat,
        timestamps: true,
        messageIDs: true,
        timer: true
    )

    /// Whether the surfaces read as dark, to pick the matching system appearance for native controls.
    var isDark: Bool { blurTint.opaque.luminance < 0.4 }
}

/// The raw settings as the bridge sends them. Unknown or malformed values fall back per field.
struct STThemeSettings: Decodable, Sendable {
    var main_text_color: String?
    var italics_text_color: String?
    var underline_text_color: String?
    var quote_text_color: String?
    var blur_tint_color: String?
    var chat_tint_color: String?
    var user_mes_blur_tint_color: String?
    var bot_mes_blur_tint_color: String?
    var shadow_color: String?
    var border_color: String?
    var shadow_width: Double?
    var blur_strength: Double?
    var avatar_style: Int?
    var chat_display: Int?
    var timestamps_enabled: Bool?
    var mesIDDisplay_enabled: Bool?
    var timer_enabled: Bool?

    var theme: STTheme {
        let base = STTheme.fallback
        func color(_ raw: String?, _ fallback: CSSColor) -> CSSColor {
            raw.flatMap(CSSColor.init(css:)) ?? fallback
        }
        return STTheme(
            body: color(main_text_color, base.body),
            emphasis: color(italics_text_color, base.emphasis),
            underline: color(underline_text_color, base.underline),
            quote: color(quote_text_color, base.quote),
            blurTint: color(blur_tint_color, base.blurTint),
            chatTint: color(chat_tint_color, base.chatTint),
            userMessage: color(user_mes_blur_tint_color, base.userMessage),
            botMessage: color(bot_mes_blur_tint_color, base.botMessage),
            shadow: color(shadow_color, base.shadow),
            border: color(border_color, base.border),
            shadowWidth: shadow_width ?? base.shadowWidth,
            blurStrength: blur_strength ?? base.blurStrength,
            avatarShape: avatar_style.flatMap(AvatarShape.init(rawValue:)) ?? base.avatarShape,
            chatDisplay: chat_display.flatMap(ChatDisplay.init(rawValue:)) ?? base.chatDisplay,
            timestamps: timestamps_enabled ?? base.timestamps,
            messageIDs: mesIDDisplay_enabled ?? base.messageIDs,
            timer: timer_enabled ?? base.timer
        )
    }
}

private struct STThemeKey: EnvironmentKey {
    static let defaultValue = STTheme.fallback
}

extension EnvironmentValues {
    var stTheme: STTheme {
        get { self[STThemeKey.self] }
        set { self[STThemeKey.self] = newValue }
    }
}
