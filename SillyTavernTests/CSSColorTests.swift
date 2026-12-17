import Testing
@testable import SillyTavern

struct CSSColorTests {
    @Test func parsesSillyTavernRGBA() throws {
        let color = try #require(CSSColor(css: "rgba(220, 220, 210, 1)"))
        #expect(abs(color.red - 220.0 / 255) < 0.0001)
        #expect(abs(color.blue - 210.0 / 255) < 0.0001)
        #expect(color.alpha == 1)
    }

    @Test func parsesFractionalAlpha() throws {
        let color = try #require(CSSColor(css: "rgba(23, 23, 23, 0.85)"))
        #expect(abs(color.alpha - 0.85) < 0.0001)
    }

    @Test func parsesSpaceSeparatedSyntax() throws {
        let color = try #require(CSSColor(css: "rgb(255 0 0 / 50%)"))
        #expect(color.red == 1)
        #expect(abs(color.alpha - 0.5) < 0.0001)
    }

    @Test func parsesHex() throws {
        let short = try #require(CSSColor(css: "#fff"))
        #expect(short == CSSColor(red: 1, green: 1, blue: 1))
        let long = try #require(CSSColor(css: "#ff000080"))
        #expect(long.red == 1)
        #expect(abs(long.alpha - 128.0 / 255) < 0.0001)
    }

    @Test func rejectsUnknownFormats() {
        #expect(CSSColor(css: "var(--SmartThemeBodyColor)") == nil)
        #expect(CSSColor(css: "") == nil)
        #expect(CSSColor(css: "rgba(1, 2)") == nil)
    }

    @Test func darkSurfacesHaveLowLuminance() throws {
        let dark = try #require(CSSColor(css: "rgba(23, 23, 23, 1)"))
        let light = try #require(CSSColor(css: "rgba(240, 240, 240, 1)"))
        #expect(dark.luminance < 0.05)
        #expect(light.luminance > 0.8)
    }
}
