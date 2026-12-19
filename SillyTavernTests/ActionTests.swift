import Foundation
import Testing
@testable import SillyTavern

/// Extension buttons and what they open, as the page describes them.
struct ActionTests {
    private func result(_ json: String) throws -> STActionResult {
        try JSONDecoder().decode(STActionResult.self, from: Data(json.utf8))
    }

    @Test func readsASubmenu() throws {
        let result = try result(#"{"opens":"menu","title":"Generate Image","items":[{"key":"action-1","label":"Yourself","icon":null},{"key":"action-2","label":"Me","icon":"iVBORw=="}]}"#)
        let menu = try #require(result.menu)
        #expect(menu.title == "Generate Image")
        #expect(menu.items.map(\.label) == ["Yourself", "Me"])
        #expect(menu.items[0].icon == nil)
        #expect(menu.items[1].icon == Data([0x89, 0x50, 0x4E, 0x47]))
    }

    @Test func readsStatusLines() throws {
        let json = #"[{"id":"a:task","label":"Objective","text":"Find the key","icon":"iVBORw==","runs":true},{"id":"a:clock","label":"Clock","text":"Day 3","icon":null,"runs":false}]"#
        let lines = try JSONDecoder().decode([STStatusLine].self, from: Data(json.utf8))
        #expect(lines.map(\.text) == ["Find the key", "Day 3"])
        #expect(lines.map(\.runs) == [true, false])
        #expect(lines[1].icon == nil)
    }

    @Test func anythingElseHasNoSubmenu() throws {
        #expect(try result(#"{"opens":"files"}"#).opens == .files)
        #expect(try result(#"{"opens":"panel"}"#).menu == nil)
    }

    @Test func aPlaceThisAppDoesNotKnowCountsAsNothing() throws {
        #expect(try result(#"{"opens":"hologram"}"#).opens == .nothing)
    }
}
