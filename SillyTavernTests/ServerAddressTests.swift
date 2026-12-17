import Foundation
import Testing
@testable import SillyTavern

struct ServerAddressTests {
    @Test func addsHttpToBareAddresses() throws {
        let url = try ServerAddress.normalize("192.168.0.24:8000")
        #expect(url.absoluteString == "http://192.168.0.24:8000")
    }

    @Test func keepsHttpsAndPathAndDropsTrailingSlash() throws {
        let url = try ServerAddress.normalize("  https://Tavern.Example.net/st/  ")
        #expect(url.absoluteString == "https://tavern.example.net/st")
    }

    @Test func dropsQueryAndFragment() throws {
        let url = try ServerAddress.normalize("tavern.example.net/?x=1#chat")
        #expect(url.absoluteString == "http://tavern.example.net")
    }

    @Test func rejectsEmptyAndOtherSchemes() {
        #expect(throws: ServerAddressError.empty) { try ServerAddress.normalize("   ") }
        #expect(throws: ServerAddressError.unsupportedScheme) { try ServerAddress.normalize("ftp://tavern.example.net") }
    }

    @Test func comparesOriginsWithDefaultPorts() throws {
        let a = try #require(URL(string: "https://tavern.example.net/"))
        let b = try #require(URL(string: "https://TAVERN.example.net:443/chat"))
        let c = try #require(URL(string: "http://tavern.example.net/"))
        #expect(ServerAddress.sameOrigin(a, b))
        #expect(!ServerAddress.sameOrigin(a, c))
    }

    @MainActor
    @Test func storeDeduplicatesAndRemembersActive() throws {
        let defaults = try #require(UserDefaults(suiteName: "ServerStoreTests-\(UUID().uuidString)"))
        let store = ServerStore(defaults: defaults)
        let url = try ServerAddress.normalize("tavern.example.net")
        let first = store.add(url: url)
        let second = store.add(url: url)
        #expect(first.id == second.id)
        store.activate(first.id)
        let reloaded = ServerStore(defaults: defaults)
        #expect(reloaded.active?.url == url)
    }
}
