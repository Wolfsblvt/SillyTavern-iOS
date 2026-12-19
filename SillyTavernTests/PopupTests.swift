import Foundation
import Testing
@testable import SillyTavern

/// Popups as the page describes them, and drafts the page changed.
struct PopupTests {
    private func decode(_ json: String) throws -> STPopup {
        try JSONDecoder().decode(STPopup.self, from: Data(json.utf8))
    }

    @Test func readsAPopupAndKeepsItsTextLiteral() throws {
        let popup = try decode(#"""
        {"id":"a","native":{"blocks":[{"style":"title","runs":[{"text":"Delete **it**?","bold":false,"italic":false,"code":false}]},
        {"style":"text","runs":[{"text":"This ","bold":false,"italic":false,"code":false},{"text":"stays","bold":true,"italic":false,"code":false}]}],
        "fields":[{"key":"field-0","type":"checkbox","label":"Also the files","hint":null,"value":"false","fromPage":true,"rows":1,"disabled":false,"focused":false}],
        "buttons":[{"key":"button-0","label":"Yes","isDefault":true,"isCancel":false,"isDestructive":false}],"leading":false,"notice":null}}
        """#)
        let content = try #require(popup.native)
        #expect(String(content.blocks[0].attributed.characters) == "Delete **it**?")
        let runs = content.blocks[1].attributed.runs.map { $0.inlinePresentationIntent }
        #expect(runs == [nil, .stronglyEmphasized])
        #expect(content.fields[0].type == .checkbox)
    }

    @Test func aPopupWithoutAnAppVersionStaysWithThePage() throws {
        #expect(try decode(#"{"id":"a","native":null}"#).native == nil)
    }

    @Test func defaultComesFirstAndCancelLast() {
        func button(_ label: String, isDefault: Bool = false, isCancel: Bool = false) -> STPopup.Button {
            STPopup.Button(key: label, label: label, isDefault: isDefault, isCancel: isCancel, isDestructive: false)
        }
        let content = STPopup.Content(
            blocks: [], fields: [],
            buttons: [button("Cancel", isCancel: true), button("One"), button("Save", isDefault: true), button("Two")],
            leading: false, notice: nil
        )
        #expect(content.stackedButtons.map(\.label) == ["Save", "One", "Two", "Cancel"])
    }

    private func change(_ text: String, was: String?) -> STDraftChange {
        STDraftChange(characterAvatar: "tomo.png", groupId: nil, chatId: "chat", text: text, was: was)
    }

    @Test func thePagesTextBecomesTheDraft() {
        #expect(change("Sam waves", was: "Sam").applied(to: "Sam") == "Sam waves")
        #expect(change("", was: "Sam").applied(to: "Sam").isEmpty)
        #expect(change("edited in full", was: nil).applied(to: "Sam") == "edited in full")
    }

    @Test func wordsTypedMeanwhileStay() {
        #expect(change("Sam waves", was: "Sam").applied(to: "Sam and") == "Sam waves and")
        #expect(change("", was: "Sam").applied(to: "something else") == "something else")
    }
}
