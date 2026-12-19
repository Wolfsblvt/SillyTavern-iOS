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

    @Test func rejectsCredentialsInTheAddress() {
        #expect(throws: ServerAddressError.containsCredentials) { try ServerAddress.normalize("https://wolf:secret@tavern.example.net") }
        #expect(throws: ServerAddressError.containsCredentials) { try ServerAddress.normalize("wolf@tavern.example.net:8000") }
    }

    @Test func writesOriginsTheWayPagesDo() throws {
        #expect(ServerOrigin(try #require(URL(string: "https://Tavern.example.net:443/st"))).serialized == "https://tavern.example.net")
        #expect(ServerOrigin(try #require(URL(string: "http://192.168.0.24:8000"))).serialized == "http://192.168.0.24:8000")
        #expect(ServerOrigin(try #require(URL(string: "http://[fd00::1]:8000"))).serialized == "http://[fd00::1]:8000")
    }

    /// A saved password answers only the server and realm it was entered for.
    @Test func savedCredentialsStayWithTheirServer() throws {
        let server = try #require(URL(string: "https://tavern.example.net"))
        let credential = BasicAuthCredential(user: "wolf", password: "synthetic", realm: "SillyTavern")
        func space(host: String = "tavern.example.net", port: Int = 443, scheme: String = "https", realm: String = "SillyTavern") -> URLProtectionSpace {
            URLProtectionSpace(host: host, port: port, protocol: scheme, realm: realm, authenticationMethod: NSURLAuthenticationMethodHTTPBasic)
        }
        #expect(credential.answers(space(), of: server))
        #expect(!credential.answers(space(port: 8443), of: server))
        #expect(!credential.answers(space(port: 80, scheme: "http"), of: server))
        #expect(!credential.answers(space(host: "other.example.net"), of: server))
        #expect(!credential.answers(space(realm: "Router"), of: server))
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

    @MainActor
    @Test func storeRemovesPasswordsFromSavedAddresses() throws {
        let defaults = try #require(UserDefaults(suiteName: "ServerStoreTests-\(UUID().uuidString)"))
        let saved = ServerProfile(url: try #require(URL(string: "https://wolf:secret@tavern.example.net/st")))
        defaults.set(try JSONEncoder().encode([saved]), forKey: "servers.v1")
        #expect(ServerStore(defaults: defaults).servers.first?.url.absoluteString == "https://tavern.example.net/st")
        let onDisk = String(decoding: try #require(defaults.data(forKey: "servers.v1")), as: UTF8.self)
        #expect(!onDisk.contains("secret"))
    }
}
