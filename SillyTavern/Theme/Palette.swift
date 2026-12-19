import SwiftUI

/// The colours, type and surfaces every native screen draws with.
///
/// In the SillyTavern look every role takes its value from the user's active SillyTavern theme
/// (the Borrowed Palette Rule in docs/DESIGN.md). The iOS look uses system colours and SF type.
struct Palette: Equatable {
    var look: AppSettings.Look
    var theme: STTheme
    var dark: Bool
    /// The scheme the app asks the system for; nil follows the system (iOS look, System mode).
    var preferredScheme: ColorScheme?

    /// The SillyTavern look takes light or dark from the theme; the iOS look from its own setting.
    init(look: AppSettings.Look, theme: STTheme, mode: AppSettings.ThemeMode, systemScheme: ColorScheme) {
        self.look = look
        self.theme = theme
        switch (look, mode) {
        case (.sillyTavern, _): preferredScheme = theme.isDark ? .dark : .light
        case (.system, .system): preferredScheme = nil
        case (.system, .light): preferredScheme = .light
        case (.system, .dark): preferredScheme = .dark
        }
        dark = (preferredScheme ?? systemScheme) == .dark
    }

    var isSillyTavern: Bool { look == .sillyTavern }

    // MARK: Colours

    var text: Color { isSillyTavern ? theme.body.opaque.color : Color(uiColor: .label) }
    var secondary: Color { text.opacity(isSillyTavern ? 0.72 : 0.6) }
    var tertiary: Color { text.opacity(isSillyTavern ? 0.52 : 0.35) }
    var separator: Color { isSillyTavern ? text.opacity(0.13) : Color(uiColor: .separator) }
    var fill: Color { isSillyTavern ? text.opacity(0.12) : Color(uiColor: .tertiarySystemFill) }

    /// The accent: SillyTavern's Quote Colour, or the iOS look's own coral.
    var accent: Color {
        if isSillyTavern { return theme.quote.opaque.color }
        return dark ? Color(red: 1, green: 0.416, blue: 0.353) : Color(red: 0.706, green: 0.157, blue: 0.122)
    }

    var quote: Color {
        if isSillyTavern { return theme.quote.opaque.color }
        return dark ? Color(red: 0.937, green: 0.741, blue: 0.478) : Color(red: 0.561, green: 0.337, blue: 0)
    }

    var danger: Color { dark ? Color(red: 1, green: 0.353, blue: 0.31) : Color(red: 0.769, green: 0.153, blue: 0.106) }
    static let favourite = Color(red: 248 / 255, green: 211 / 255, blue: 0)

    /// Bars, panels, sheets, menus, the swipe bar and the composer.
    var surface: Color { isSillyTavern ? theme.blurTint.color : Color(uiColor: .secondarySystemBackground) }
    /// The screen behind lists, under the chat background.
    var background: Color { isSillyTavern ? theme.chatTint.opaque.color : Color(uiColor: .systemBackground) }
    var chatTint: Color { isSillyTavern ? theme.chatTint.color : .clear }
    var border: Color { isSillyTavern ? theme.border.color : Color(uiColor: .separator) }

    // MARK: Type

    enum TextStyle {
        case title, section, body, message, speaker, note, meta, command

        var size: CGFloat {
            switch self {
            case .title: 22
            case .section: 17
            case .body: 16
            case .message: 16
            case .speaker: 15
            case .note: 14
            case .meta: 12
            case .command: 15
            }
        }

        var relativeTo: Font.TextStyle {
            switch self {
            case .title: .title2
            case .section: .headline
            case .body, .message: .body
            case .speaker, .note: .subheadline
            case .meta: .caption
            case .command: .callout
            }
        }

        var semibold: Bool {
            switch self {
            case .title, .section, .speaker, .command: true
            case .body, .message, .note, .meta: false
            }
        }
    }

    /// The type scale from DESIGN.md. Every size scales with Dynamic Type.
    func font(_ style: TextStyle) -> Font {
        if style == .command {
            return .system(style.relativeTo, design: .monospaced).weight(.semibold)
        }
        if isSillyTavern {
            let name = style.semibold ? "NotoSans-SemiBold" : "NotoSans-Regular"
            return .custom(name, size: style.size, relativeTo: style.relativeTo)
        }
        switch style {
        case .title: return .title2.weight(.bold)
        case .section: return .headline
        case .body, .message: return .body
        case .speaker: return .subheadline.weight(.semibold)
        case .note: return .subheadline
        case .meta: return .caption
        case .command: return .callout
        }
    }

    // MARK: Shape

    var panelRadius: CGFloat { isSillyTavern ? 10 : 14 }
    var buttonRadius: CGFloat { isSillyTavern ? 8 : 12 }
    var fieldRadius: CGFloat { isSillyTavern ? 6 : 10 }
}

extension EnvironmentValues {
    @Entry var palette = Palette(look: .sillyTavern, theme: .fallback, mode: .system, systemScheme: .dark)
}

// MARK: - Surfaces

/// SillyTavern's floating surface: the theme's blur tint over a blur, with a 1px border line.
/// When the theme's border is transparent, no line shows, exactly as in SillyTavern.
struct PanelBackground: ViewModifier {
    @Environment(\.palette) private var palette
    var radius: CGFloat?
    var edges: Edge.Set = .all

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius ?? palette.panelRadius, style: .continuous)
        content
            .background {
                ZStack {
                    if palette.isSillyTavern {
                        shape.fill(.ultraThinMaterial)
                        shape.fill(palette.surface)
                    } else {
                        shape.fill(.regularMaterial)
                    }
                }
            }
            .overlay {
                if palette.isSillyTavern {
                    shape.strokeBorder(palette.border, lineWidth: 1)
                }
            }
    }
}

/// A full-width bar (header, bottom band) in the theme's blur tint.
struct BarBackground: ViewModifier {
    @Environment(\.palette) private var palette
    var edge: VerticalEdge

    func body(content: Content) -> some View {
        content.background {
            ZStack {
                if palette.isSillyTavern {
                    Rectangle().fill(.ultraThinMaterial)
                    Rectangle().fill(palette.surface)
                } else {
                    Rectangle().fill(.bar)
                }
            }
            .overlay(alignment: edge == .top ? .bottom : .top) {
                Rectangle().fill(palette.isSillyTavern ? palette.border : palette.separator).frame(height: 1)
            }
            .ignoresSafeArea(edges: edge == .top ? .top : .bottom)
        }
    }
}

extension View {
    func panel(radius: CGFloat? = nil) -> some View { modifier(PanelBackground(radius: radius)) }
    func bar(_ edge: VerticalEdge) -> some View { modifier(BarBackground(edge: edge)) }

    /// Applies the palette's text colour, accent and colour scheme to a screen.
    func paletteStyled(_ palette: Palette) -> some View {
        self
            .environment(\.palette, palette)
            .environment(\.stTheme, palette.theme)
            .foregroundStyle(palette.text)
            .tint(palette.accent)
            .preferredColorScheme(palette.preferredScheme)
    }
}

// MARK: - SillyTavern's own marks

/// SillyTavern's square checkbox in the SillyTavern look; the system switch in the iOS look.
struct PaletteToggleStyle: ToggleStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        if palette.isSillyTavern {
            Button {
                configuration.isOn.toggle()
            } label: {
                HStack(spacing: 12) {
                    configuration.label.frame(maxWidth: .infinity, alignment: .leading)
                    ZStack {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(configuration.isOn ? palette.text : .clear)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(palette.text.opacity(configuration.isOn ? 1 : 0.6), lineWidth: 1.5)
                        if configuration.isOn {
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundStyle(palette.surface.opacity(1))
                        }
                    }
                    .frame(width: 22, height: 22)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(configuration.isOn ? "On" : "Off")
            .accessibilityAddTraits(.isToggle)
        } else {
            Toggle(configuration)
        }
    }
}

/// The primary action: a Quote Colour button in the SillyTavern look.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.palette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(palette.font(.section))
            .foregroundStyle(palette.isSillyTavern ? Color.black.opacity(0.85) : .white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(
                RoundedRectangle(cornerRadius: palette.buttonRadius, style: .continuous)
                    .fill(palette.accent.opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4))
            )
    }
}

/// A row that opens a panel in full SillyTavern, marked with SillyTavern's outward arrow.
struct OpensInSillyTavern: View {
    @Environment(\.palette) private var palette

    var body: some View {
        Image(systemName: "arrow.up.forward.square")
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(palette.tertiary)
            .accessibilityLabel("Opens in SillyTavern")
    }
}
