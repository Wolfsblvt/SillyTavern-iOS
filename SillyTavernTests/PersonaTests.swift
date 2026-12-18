import Foundation
import Testing
@testable import SillyTavern

/// Why a persona is in use, in SillyTavern's order: the chat, then the character or group, then the default.
struct PersonaTests {
    private let sam = STPersona(avatar: "sam.png", name: "Sam", isDefault: true)
    private let halden = STPersona(avatar: "halden.png", name: "Halden")
    private let arlo = STPersona(avatar: "arlo.png", name: "Arlo")

    private func reason(_ list: [STPersona], using current: String, canLock: Bool = true, asks: Bool = true) -> STPersonas.Reason? {
        STPersonas(current: current, list: list, canLock: canLock, asks: asks).reason
    }

    @Test func chatLockComesFirst() {
        var halden = self.halden, arlo = self.arlo
        halden.inChat = true
        arlo.withSubject = true
        #expect(reason([sam, halden, arlo], using: "halden.png") == .chat)
        #expect(reason([sam, halden, arlo], using: "arlo.png") == .temporary(next: "Halden"))
    }

    @Test func connectedPersonasComeBeforeTheDefault() {
        var halden = self.halden, arlo = self.arlo
        halden.withSubject = true
        #expect(reason([sam, halden, arlo], using: "halden.png") == .subject)
        #expect(reason([sam, halden, arlo], using: "sam.png") == .temporary(next: "Halden"))
        arlo.withSubject = true
        #expect(reason([sam, halden, arlo], using: "sam.png") == .temporary(next: nil))
        #expect(reason([sam, halden, arlo], using: "sam.png", asks: false) == .temporary(next: "Halden"))
    }

    @Test func defaultAppliesWhereNothingElseDoes() {
        #expect(reason([sam, halden], using: "sam.png") == .byDefault)
        #expect(reason([sam, halden], using: "halden.png") == .temporary(next: "Sam"))
        #expect(reason([halden, arlo], using: "arlo.png") == .unlocked)
        #expect(reason([sam], using: "sam.png", canLock: false) == nil)
    }
}
