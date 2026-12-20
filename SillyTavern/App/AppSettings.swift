import Foundation
import Observation
import UIKit

/// Settings that belong to this app. Everything else lives in SillyTavern.
/// See docs/design/experience.md, "Settings".
@MainActor
@Observable
final class AppSettings {
    enum Look: String, CaseIterable { case sillyTavern, system }
    enum ThemeMode: String, CaseIterable { case system, light, dark }
    enum StageMode: String, CaseIterable { case onDemand, always }
    /// What stands beside the chat where there is room for one thing.
    enum Beside: String, CaseIterable { case character, list, nothing }

    var look: Look { didSet { save() } }
    var themeMode: ThemeMode { didSet { save() } }
    var stage: StageMode { didSet { save() } }
    var beside: Beside { didSet { save() } }
    /// Where there is room for both, each shows or hides on its own.
    var listColumn: Bool { didSet { save() } }
    var characterColumn: Bool { didSet { save() } }
    var avatarsOnEveryMessage: Bool { didSet { save() } }
    var colourQuotes: Bool { didSet { save() } }
    var dragToSwipe: Bool { didSet { save() } }
    var edgeBack: Bool { didSet { save() } }
    var notifyReplies: Bool { didSet { save() } }
    var notifyFailures: Bool { didSet { save() } }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        look = Look(rawValue: defaults.string(forKey: "look") ?? "") ?? .sillyTavern
        themeMode = ThemeMode(rawValue: defaults.string(forKey: "themeMode") ?? "") ?? .system
        stage = StageMode(rawValue: defaults.string(forKey: "stage") ?? "") ?? .onDemand
        // The open Duo is a book: the character on one side, the chat on the other.
        beside = Beside(rawValue: defaults.string(forKey: "beside") ?? "") ?? (UIDevice.current.userInterfaceIdiom == .pad ? .list : .character)
        listColumn = defaults.object(forKey: "listColumn") as? Bool ?? true
        characterColumn = defaults.object(forKey: "characterColumn") as? Bool ?? true
        avatarsOnEveryMessage = defaults.object(forKey: "avatars") as? Bool ?? false
        colourQuotes = defaults.object(forKey: "quotes") as? Bool ?? true
        dragToSwipe = defaults.object(forKey: "dragSwipe") as? Bool ?? true
        edgeBack = defaults.object(forKey: "edgeBack") as? Bool ?? true
        notifyReplies = defaults.object(forKey: "notifyReplies") as? Bool ?? true
        notifyFailures = defaults.object(forKey: "notifyFailures") as? Bool ?? true
    }

    private func save() {
        defaults.set(look.rawValue, forKey: "look")
        defaults.set(themeMode.rawValue, forKey: "themeMode")
        defaults.set(stage.rawValue, forKey: "stage")
        defaults.set(beside.rawValue, forKey: "beside")
        defaults.set(listColumn, forKey: "listColumn")
        defaults.set(characterColumn, forKey: "characterColumn")
        defaults.set(avatarsOnEveryMessage, forKey: "avatars")
        defaults.set(colourQuotes, forKey: "quotes")
        defaults.set(dragToSwipe, forKey: "dragSwipe")
        defaults.set(edgeBack, forKey: "edgeBack")
        defaults.set(notifyReplies, forKey: "notifyReplies")
        defaults.set(notifyFailures, forKey: "notifyFailures")
    }

    /// What the page needs to know to present the transcript the way these settings ask.
    /// `textSize` is the size of message text after iOS scaled it to the user's setting.
    func pageOptions(dark: Bool, textSize: CGFloat) -> [String: Any] {
        [
            "look": look.rawValue,
            "dark": dark,
            "textSize": Double(textSize),
            "avatars": avatarsOnEveryMessage,
            "quotes": colourQuotes,
            "dragSwipe": dragToSwipe,
        ]
    }
}
