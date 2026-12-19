import Foundation
import Testing
@testable import SillyTavern

/// Character cards that Files or another app opens with the app.
@MainActor
struct OpenedCardTests {
    private func model() throws -> AppModel {
        let defaults = try #require(UserDefaults(suiteName: "OpenedCardTests-\(UUID().uuidString)"))
        return AppModel(servers: ServerStore(defaults: defaults), settings: AppSettings(defaults: defaults))
    }

    /// A card file in a folder of its own.
    private func card(_ name: String, in folder: URL) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: name)
        try Data(#"{"name":"Oriel"}"#.utf8).write(to: url)
        return url
    }

    @Test func aCardWaitsForAServer() async throws {
        let model = try model()
        let url = try card("oriel.json", in: .temporaryDirectory.appending(path: UUID().uuidString))
        model.take(card: url)
        await model.importOpenedCards()
        let waiting = try #require(model.openedCards.first)
        #expect(waiting.name == "oriel.json")
        #expect(waiting.type == "application/json")
        #expect(!model.canImportCards)
        // Not the app's own copy, so it stays.
        #expect(FileManager.default.fileExists(atPath: url.path))
    }

    @Test func theHandedOverCopyIsRemoved() throws {
        let model = try model()
        let url = try card("oriel-\(UUID().uuidString).json", in: .documentsDirectory.appending(path: "Inbox"))
        model.take(card: url)
        #expect(model.openedCards.count == 1)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func otherLinksAndMissingFilesAreIgnored() throws {
        let model = try model()
        model.take(card: try #require(URL(string: "https://example.com/card.png")))
        model.take(card: .temporaryDirectory.appending(path: "missing-\(UUID().uuidString).png"))
        #expect(model.openedCards.isEmpty)
    }

    @Test func onlyTheAppsOwnInboxCounts() {
        #expect(PickedFile.isHandedOverCopy(URL(filePath: "/app/Documents/Inbox/card.png"), home: "/app"))
        #expect(PickedFile.isHandedOverCopy(URL(filePath: "/app/tmp/com.wolfsblvt.sillytavern-Inbox/card.png"), home: "/app"))
        #expect(!PickedFile.isHandedOverCopy(URL(filePath: "/app/Documents/card.png"), home: "/app"))
        #expect(!PickedFile.isHandedOverCopy(URL(filePath: "/other/Inbox/card.png"), home: "/app"))
    }
}
