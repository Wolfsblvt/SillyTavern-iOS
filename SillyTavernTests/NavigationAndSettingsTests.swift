import Foundation
import Testing
@testable import SillyTavern

@MainActor
struct NavigationAndSettingsTests {
    @Test func phonePushesOntoTheCurrentTabAndSkipsDuplicates() {
        let navigator = Navigator()
        navigator.show(.profile(.character("Mirelle.png")), fromList: true)
        navigator.show(.chat(.character("Mirelle.png")))
        navigator.show(.chat(.character("Mirelle.png")))
        #expect(navigator.chatsPath == [.profile(.character("Mirelle.png")), .chat(.character("Mirelle.png"))])
        navigator.tab = .library
        navigator.show(.profile(.group("7")))
        #expect(navigator.libraryPath == [.profile(.group("7"))])
        #expect(navigator.openChatSubject == nil)
    }

    @Test func wideReplacesTheDetailFromTheListAndPushesWithinIt() {
        let navigator = Navigator()
        navigator.layout = .wide
        navigator.show(.chat(.character("Tomo.png")), fromList: true)
        navigator.show(.profile(.character("Tomo.png")))
        navigator.show(.chat(.group("3")), fromList: true)
        #expect(navigator.detailPath == [.chat(.group("3"))])
        #expect(navigator.openChatSubject == .group("3"))
        #expect(navigator.chatsPath.isEmpty)
    }

    @Test func whatIsOpenStaysOpenWhenTheLayoutChanges() {
        let navigator = Navigator()
        navigator.tab = .library
        navigator.show(.profile(.character("Tomo.png")), fromList: true)
        navigator.show(.chat(.character("Tomo.png")))
        navigator.layout = .wide
        #expect(navigator.path == [.profile(.character("Tomo.png")), .chat(.character("Tomo.png"))])
        navigator.layout = .columns
        navigator.show(.chat(.group("3")), fromList: true)
        navigator.layout = .tall
        #expect(navigator.libraryPath == [.chat(.group("3"))])
        #expect(navigator.openChatSubject == .group("3"))
    }

    @Test(arguments: [
        ("iPhone", 402, 874, false, .phone), ("iPhone on its side", 874, 402, false, .phone), ("large iPhone on its side", 956, 440, true, .wide),
        ("Duo closed", 466, 678, false, .phone), ("Duo open", 951, 669, true, .wide), ("Duo open, upright", 669, 951, true, .tall),
        ("iPad", 1194, 834, true, .columns), ("iPad upright", 834, 1194, true, .wide), ("large iPad upright", 1032, 1376, true, .wide), ("half an iPad", 594, 834, true, .tall),
    ] as [(String, Double, Double, Bool, AppLayout)])
    func layoutFitsTheWindow(device: String, width: Double, height: Double, isRegular: Bool, expected: AppLayout) {
        #expect(AppLayout(window: CGSize(width: width, height: height), isRegular: isRegular) == expected, "\(device)")
    }

    @Test func noOldChatStaysBehindInTheOtherTab() {
        let navigator = Navigator()
        navigator.show(.chat(.character("Tomo.png")), fromList: true)
        navigator.layout = .wide
        navigator.tab = .library
        navigator.show(.chat(.group("3")), fromList: true)
        navigator.layout = .phone
        #expect(navigator.libraryPath == [.chat(.group("3"))])
        #expect(navigator.chatsPath.isEmpty)
    }

    @Test func chatScreenFollowsTheChatSillyTavernHasOpen() {
        let navigator = Navigator()
        navigator.follow(.character("Tomo.png"))
        #expect(navigator.path.isEmpty)
        navigator.show(.profile(.character("Mirelle.png")))
        navigator.show(.chat(.character("Mirelle.png")))
        navigator.follow(.group("3"))
        #expect(navigator.path == [.profile(.character("Mirelle.png")), .chat(.group("3"))])
        navigator.follow(nil)
        #expect(navigator.path == [.profile(.character("Mirelle.png"))])
    }

    @Test func settingsPersistAndReachThePage() throws {
        let defaults = try #require(UserDefaults(suiteName: "AppSettingsTests-\(UUID().uuidString)"))
        let settings = AppSettings(defaults: defaults)
        #expect(settings.look == .sillyTavern)
        #expect(settings.edgeBack)
        settings.look = .system
        settings.avatarsOnEveryMessage = true
        settings.dragToSwipe = false
        #expect(settings.notifyReplies && settings.notifyFailures)
        settings.notifyFailures = false
        settings.beside = .nothing
        settings.characterColumn = false
        let reloaded = AppSettings(defaults: defaults)
        #expect(reloaded.look == .system)
        #expect(reloaded.beside == .nothing && reloaded.listColumn && !reloaded.characterColumn)
        #expect(reloaded.notifyReplies && !reloaded.notifyFailures)
        let options = reloaded.pageOptions(dark: true, textSize: 22)
        #expect(options["look"] as? String == "system")
        #expect(options["dark"] as? Bool == true)
        #expect(options["avatars"] as? Bool == true)
        #expect(options["dragSwipe"] as? Bool == false)
        #expect(options["textSize"] as? Double == 22)
    }

    @Test(arguments: [("Mirelle Vance", "Mirelle"), ("Professor Aldous Quill", "Aldous"), ("The Narrator", "Narrator"), ("Tomo", "Tomo"), ("", "")])
    func shortNamesLeaveOutATitle(name: String, short: String) {
        #expect(name.shortName == short)
    }
}
