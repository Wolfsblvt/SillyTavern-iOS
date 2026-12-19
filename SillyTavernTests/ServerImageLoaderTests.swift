import Foundation
import Testing
import WebKit
@testable import SillyTavern

@MainActor
struct ServerImageLoaderTests {
    private let loader = ServerImageLoader(baseURL: URL(string: "https://st.example.test/base")!, dataStore: .nonPersistent())

    @Test func resolvesEncodedServerPaths() {
        let url = loader.url(forServerPath: "/thumbnail?type=avatar&file=Tomo.png")
        #expect(url?.absoluteString == "https://st.example.test/base/thumbnail?type=avatar&file=Tomo.png")
    }

    /// Character Expressions reports sprite paths with raw spaces, such as /characters/Mirelle Vance/joy.png?t=1.
    @Test func encodesRawSpritePaths() {
        let url = loader.url(forServerPath: "/characters/Mirelle Vance/joy.png?t=20261217163136")
        #expect(url?.absoluteString == "https://st.example.test/base/characters/Mirelle%20Vance/joy.png?t=20261217163136")
    }

    @Test func followsRedirectsOnlyOnTheServer() async throws {
        let server = try #require(URL(string: "https://st.example.test/base"))
        let delegate = ImageRequestDelegate(server: server, credential: nil)
        let task = URLSession.shared.dataTask(with: server)
        let response = try #require(HTTPURLResponse(url: server, statusCode: 302, httpVersion: nil, headerFields: nil))
        func follow(_ address: String) async throws -> URLRequest? {
            let request = URLRequest(url: try #require(URL(string: address)))
            return await delegate.urlSession(.shared, task: task, willPerformHTTPRedirection: response, newRequest: request)
        }
        #expect(try await follow("https://st.example.test/base/img/ai4.png") != nil)
        #expect(try await follow("https://login.example.test/") == nil)
        #expect(try await follow("http://st.example.test/base/img/ai4.png") == nil)
    }

    @Test func refusesOtherOrigins() {
        #expect(loader.url(forServerPath: "https://elsewhere.example.test/x.png") == nil)
    }
}
