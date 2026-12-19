import XCTest

/// The app on a real SillyTavern: the server's chats, a conversation, a sent message and its streamed
/// reply in SillyTavern's own transcript, then full SillyTavern and back to the same page.
///
/// The connected journey needs a disposable SillyTavern with the synthetic fixtures
/// (testing/fixtures/serve-sillytavern.sh); scripts/ci-ios.sh passes its address as ST_SERVER_URL.
/// Without one, only the connect screen is checked. Screenshots are kept in the result bundle.
final class ConnectedJourneyTests: XCTestCase {
    private var serverURL: String? {
        ProcessInfo.processInfo.environment["ST_SERVER_URL"].flatMap { $0.isEmpty ? nil : $0 }
    }

    @MainActor
    func testConnectScreenWithoutAServer() throws {
        try XCTSkipIf(serverURL != nil, "A test SillyTavern is set; the connected journey covers launch.")
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.textFields["server-address"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["connect"].exists)
        keepScreenshot(app, "Connect")
    }

    @MainActor
    func testConnectedJourney() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        // Phone and iPad run against one server, so each talks to its own character.
        let pad = UIDevice.current.userInterfaceIdiom == .pad
        let character = pad ? "Juniper" : "Tomo"
        let message = pad ? "Status report, please." : "are you still awake?"
        let replyHints = pad ? ["Course corrected"] : ["bakery", "hear me out", "7pm", "funniest"]

        // The home: the server's chats.
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", character)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 200), "The chats of the test SillyTavern did not appear. On screen: \(visibleText(app))")
        keepScreenshot(app, "Chats")
        row.tap()

        // The conversation: the native composer over SillyTavern's transcript.
        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)
        composer.tap()
        composer.typeText(message)
        app.buttons["send"].tap()

        XCTAssertTrue(webText(app, [message]).waitForExistence(timeout: 30), "The sent message did not reach the transcript.")
        XCTAssertTrue(webText(app, replyHints).waitForExistence(timeout: 60), "No reply streamed into the transcript.")
        waitUntil(app.buttons["send"], "label == 'Send'", timeout: 30)
        keepScreenshot(app, "Conversation")
        assertInView(webText(app, replyHints), above: composer, "The reply is behind the dock or the keyboard.")

        // Full SillyTavern shows the same page, then hands it back.
        app.buttons["Add and open: attachments, tools and SillyTavern"].tap()
        let original = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "This chat, original interface")).firstMatch
        XCTAssertTrue(original.waitForExistence(timeout: 10))
        original.tap()
        let back = app.buttons["back-to-app"]
        XCTAssertTrue(back.waitForExistence(timeout: 20))
        XCTAssertTrue(webText(app, [message]).waitForExistence(timeout: 10), "Full SillyTavern does not show the same chat.")
        XCTAssertLessThan(back.frame.minX, 60, "Full SillyTavern does not fill the screen.")
        keepScreenshot(app, "Full SillyTavern")

        back.tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 20))
        XCTAssertTrue(webText(app, [message]).waitForExistence(timeout: 10), "The transcript was lost on the way back.")
        keepScreenshot(app, "Back in the app")

        // A reply that arrives while the chat isn't on screen gives it a dot in the list, until it is opened.
        // On iPad the list stands beside the chat, so the chat stays on screen.
        if pad { return }
        composer.tap()
        // The mock model answers this one after ten seconds, with more than fits on the screen.
        composer.typeText("Take a moment.")
        app.buttons["send"].tap()
        waitUntil(app.buttons["send"], "label == 'Stop'", timeout: 30)
        app.buttons["Back to Chats"].tap()
        let unread = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS 'New message'", character)).firstMatch
        XCTAssertTrue(unread.waitForExistence(timeout: 60), "The new reply has no dot in the list. On screen: \(visibleText(app))")
        keepScreenshot(app, "Unread")
        unread.tap()
        XCTAssertTrue(webText(app, ["worth the wait"]).waitForExistence(timeout: 30))
        Thread.sleep(forTimeInterval: 2)
        keepScreenshot(app, "Opened where the new part begins")
        assertBeginsAtTheTop(webText(app, ["worth the wait"]), in: app)
        app.buttons["Back to Chats"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertFalse(unread.exists, "The dot stayed after the chat was opened.")
    }

    /// Accessibility text sizes reach SillyTavern's transcript too, not only the app's own screens.
    @MainActor
    func testLargeText() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the large text check.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server, "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()

        let character = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mirelle Vance'")).firstMatch
        XCTAssertTrue(character.waitForExistence(timeout: 200), "The chats of the test SillyTavern did not appear. On screen: \(visibleText(app))")
        keepScreenshot(app, "Large text, chats")
        character.tap()

        // One short word is one line, so its height tells the size of the text.
        let speaker = app.webViews.staticTexts["User"].firstMatch
        XCTAssertTrue(speaker.waitForExistence(timeout: 60), "The transcript did not appear. On screen: \(visibleText(app))")
        keepScreenshot(app, "Large text, conversation")
        XCTAssertGreaterThan(speaker.frame.height, 30, "The transcript doesn't follow the text size.")
    }

    /// Turning the device breaks every line of a chat anew. The end stays the end, and what was being read stays in view.
    @MainActor
    func testTurningTheDevice() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        let device = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? ""
        try XCTSkipIf(device.contains("Duo") && poseURL == nil, "XCTest can't turn an iPhone Duo without testing/simulator/pose.py.")
        continueAfterFailure = false
        executionTimeAllowance = 480
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()
        defer { XCUIDevice.shared.orientation = .portrait }

        let character = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mirelle Vance'")).firstMatch
        XCTAssertTrue(character.waitForExistence(timeout: 200), "The chats of the test SillyTavern did not appear. On screen: \(visibleText(app))")
        character.tap()
        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)
        // Her longest chat has 141 messages.
        app.descendants(matching: .any).matching(identifier: "chat-title").firstMatch.tap()
        let longChat = app.buttons.matching(NSPredicate(format: "label CONTAINS 'The first climb'")).firstMatch
        XCTAssertTrue(longChat.waitForExistence(timeout: 30), "Her other chats did not appear. On screen: \(visibleText(app))")
        longChat.tap()
        waitUntil(app.descendants(matching: .any).matching(identifier: "chat-title").firstMatch, "label CONTAINS 'The first climb'", timeout: 60)
        waitUntil(composer, "isEnabled == true", timeout: 60)

        let last = try XCTUnwrap(try messageTimes(app).last, "The long chat shows no messages. On screen: \(visibleText(app))").label
        try turn(app, .landscapeLeft)
        keepScreenshot(app, "Turned, the end")
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "stage").firstMatch.exists, "The character is not beside the chat.")
            XCTAssertTrue(app.buttons["Hide the chat list"].exists, "The chat list can't be hidden.")
        }
        try assertShown(last, app, above: composer, "The end of the chat is out of view after turning the device.")
        try turn(app, .portrait)
        try assertShown(last, app, above: composer, "The end of the chat is out of view after turning the device back.")

        for _ in 0..<3 { app.webViews.firstMatch.swipeDown(velocity: .fast) }
        Thread.sleep(forTimeInterval: 2)
        let header = app.descendants(matching: .any).matching(identifier: "chat-title").firstMatch.frame.maxY
        let before = try XCTUnwrap(try messageTimes(app).first { $0.frame.minY > header + 10 })
        XCTAssertNotEqual(before.label, last, "The chat did not scroll.")
        keepScreenshot(app, "Before turning, further up")
        try turn(app, .landscapeLeft)
        keepScreenshot(app, "Turned, further up")
        let turned = try XCTUnwrap(try messageTimes(app).first { $0.label == before.label }).frame.minY
        XCTAssertLessThan(abs(turned - before.frame.minY), 400, "What was being read is out of view after turning the device.")
        try turn(app, .portrait)
        let after = try XCTUnwrap(try messageTimes(app).first { $0.label == before.label }).frame.minY
        XCTAssertLessThan(abs(after - before.frame.minY), 40, "What was being read moved after turning the device and back.")
    }

    /// The iPhone Duo opened while a chat is on screen, turned upright and closed again. The chat stays where it was.
    @MainActor
    func testOpeningTheDuo() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        try XCTSkipIf(poseURL == nil, "Only an iPhone Duo can be opened, with testing/simulator/pose.py.")
        continueAfterFailure = false
        executionTimeAllowance = 480
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let character = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mirelle Vance'")).firstMatch
        XCTAssertTrue(character.waitForExistence(timeout: 200), "The chats of the test SillyTavern did not appear. On screen: \(visibleText(app))")
        character.tap()
        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)
        let folded = app.windows.firstMatch.frame
        let last = try XCTUnwrap(try messageTimes(app).last, "The chat shows no messages. On screen: \(visibleText(app))").label

        try pose(hinge: 180, held: "portrait")
        waitForFrame(app, "The app did not move to the inner display") { $0.width > $0.height && $0.width > folded.width }
        keepScreenshot(app, "Duo open")
        try assertShown(last, app, above: composer, "The end of the chat is out of view after opening the Duo.")
        // An open book: the character up to the fold, and the chat from there.
        let middle = app.windows.firstMatch.frame.midX
        let stage = app.descendants(matching: .any).matching(identifier: "stage").firstMatch
        XCTAssertTrue(stage.waitForExistence(timeout: 10), "The character is not beside the chat.")
        XCTAssertEqual(stage.frame.maxX, middle, accuracy: 2, "The character does not end at the fold.")
        XCTAssertEqual(app.webViews.firstMatch.frame.minX, middle, accuracy: 2, "The chat does not begin at the fold.")
        app.buttons["Show the chat list"].tap()
        let list = app.textFields["Search chats"].firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 10), "The chat list did not take the character's place.")
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(stage.exists, "The character stayed beside the chat list.")
        keepScreenshot(app, "Duo open, chat list")
        app.buttons["Wider text"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertLessThan(app.webViews.firstMatch.frame.minX, 100, "The chat did not take the whole width.")
        keepScreenshot(app, "Duo open, wider text")
        try assertShown(last, app, above: composer, "The end of the chat is out of view after changing what stands beside it.")
        app.buttons["Show the character"].tap()
        XCTAssertTrue(stage.waitForExistence(timeout: 10), "The character did not come back.")

        try pose(held: "landscape-left")
        waitForFrame(app, "The app did not turn on the inner display") { $0.height > $0.width && $0.width > folded.width }
        keepScreenshot(app, "Duo open, upright")
        try assertShown(last, app, above: composer, "The end of the chat is out of view after turning the open Duo.")

        try pose(hinge: 0, held: "portrait")
        waitForFrame(app, "The app did not move back to the outer display") { $0.size == folded.size }
        keepScreenshot(app, "Duo closed again")
        try assertShown(last, app, above: composer, "The end of the chat is out of view after closing the Duo.")
    }

    /// Where the tests ask for the iPhone Duo to be folded or turned. Not set on other devices.
    private var poseURL: String? {
        ProcessInfo.processInfo.environment["ST_POSE_URL"].flatMap { $0.isEmpty ? nil : $0 }
    }

    /// Once the Duo was folded or turned, only the helper can take its picture.
    private var isPosed = false

    private func pose(hinge: Int? = nil, held: String) throws {
        if !isPosed {
            isPosed = true
            // Also after a failure, so that the next test starts with the Duo folded and upright.
            addTeardownBlock { [weak self] in try self?.pose(hinge: 0, held: "portrait") }
        }
        let query = [URLQueryItem(name: "held", value: held)] + (hinge.map { [URLQueryItem(name: "hinge", value: String($0))] } ?? [])
        let problem = try askPoseHelper(query).problem
        XCTAssertNil(problem, "The Duo could not be folded or turned.")
    }

    private func askPoseHelper(_ query: [URLQueryItem]) throws -> (answer: Data, problem: String?) {
        var address = try XCTUnwrap(URLComponents(string: try XCTUnwrap(poseURL)))
        address.queryItems = query
        let answered = expectation(description: "The helper on the Mac answered")
        nonisolated(unsafe) var problem: String?
        nonisolated(unsafe) var answer = Data()
        URLSession.shared.dataTask(with: try XCTUnwrap(address.url)) { data, response, error in
            if (response as? HTTPURLResponse)?.statusCode != 200 {
                problem = error.map(String.init(describing:)) ?? data.map { String(decoding: $0, as: UTF8.self) } ?? "no answer"
            }
            answer = data ?? Data()
            answered.fulfill()
        }.resume()
        wait(for: [answered], timeout: 60)
        return (answer, problem)
    }

    @MainActor
    private func waitForFrame(_ app: XCUIApplication, _ message: String, _ fits: @escaping (CGRect) -> Bool) {
        // On the open Duo, the app itself is reported as held upright.
        let window = app.windows.firstMatch
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate { window, _ in
            (window as? XCUIElement).map { $0.exists && fits($0.frame) } ?? false
        }, object: window)
        if XCTWaiter.wait(for: [expected], timeout: 20) != .completed {
            keepScreenshot(app, message)
            XCTFail("\(message): \(window.frame)")
        }
        Thread.sleep(forTimeInterval: 1.5)
    }

    @MainActor
    private func turn(_ app: XCUIApplication, _ orientation: UIDeviceOrientation) throws {
        if poseURL != nil {
            try pose(held: orientation.isLandscape ? "landscape-left" : "portrait")
        } else {
            XCUIDevice.shared.orientation = orientation
        }
        let wide = orientation.isLandscape
        waitForFrame(app, "The app did not turn") { ($0.width > $0.height) == wide }
    }

    /// When each message was sent, which no two messages of the long chat share. Read in one go, as asking for each takes minutes.
    @MainActor
    private func messageTimes(_ app: XCUIApplication) throws -> [(label: String, frame: CGRect)] {
        func texts(in element: XCUIElementSnapshot) -> [(label: String, frame: CGRect)] {
            let isTime = element.elementType == .staticText && element.label.range(of: #"\d:\d\d\s[AP]M$"#, options: .regularExpression) != nil
            return (isTime ? [(element.label, element.frame)] : []) + element.children.flatMap(texts)
        }
        return texts(in: try app.webViews.firstMatch.snapshot())
    }

    @MainActor
    private func assertShown(_ time: String, _ app: XCUIApplication, above dock: XCUIElement, _ message: String) throws {
        let frame = try XCTUnwrap(try messageTimes(app).first { $0.label == time }, message).frame
        XCTAssertTrue(frame.minY > 0 && frame.maxY <= dock.frame.minY, "\(message) It is at \(frame), the dock at \(dock.frame).")
    }

    /// A release without the core changes the app needs: the app says so, and full SillyTavern works in it.
    @MainActor
    func testServerTooOldForTheApp() throws {
        let server = ProcessInfo.processInfo.environment["ST_OLD_SERVER_URL"] ?? ""
        try XCTSkipIf(server.isEmpty, "Set ST_OLD_SERVER_URL to a SillyTavern that is too old for the app.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let title = app.staticTexts["This SillyTavern is too old for the app"]
        XCTAssertTrue(title.waitForExistence(timeout: 200), "The app did not say that the server is too old. On screen: \(visibleText(app))")
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'runs SillyTavern 1.' AND label CONTAINS 'getContext().chatInput'")).firstMatch.exists,
            "The version or what it lacks is missing. On screen: \(visibleText(app))"
        )
        keepScreenshot(app, "Too old")

        app.buttons["open-full-only"].tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 10))
        XCTAssertTrue(webText(app, ["SillyTavern 1.", "Recent Chats"]).waitForExistence(timeout: 30), "Full SillyTavern does not show. On screen: \(visibleText(app))")
        keepScreenshot(app, "Too old, full SillyTavern")

        app.buttons["Close"].tap()
        XCTAssertTrue(app.textFields["server-address"].waitForExistence(timeout: 10), "Close did not lead back to the address.")
    }

    /// The app's own words on screen, so a failed run's log says which state it was stuck in.
    @MainActor
    private func visibleText(_ app: XCUIApplication) -> String {
        // One snapshot: looking the texts up one by one fails the test when the screen changes meanwhile.
        func texts(_ element: XCUIElementSnapshot) -> [String] {
            let own = switch element.elementType {
            case .staticText: [element.label]
            case .button: ["[\(element.label)]"]
            default: [String]()
            }
            return own + element.children.flatMap { texts($0) }
        }
        guard let screen = try? app.snapshot() else { return "nothing readable" }
        // A long chat fills the middle. What matters is mostly at its end and around it.
        let all = texts(screen).map { String($0.prefix(60)) }
        return (all.count > 60 ? all.prefix(15) + ["..."] + all.suffix(45) : all[...]).joined(separator: " | ")
    }

    /// A reply that fails says why at the end of the chat and can be tried again. A stopped one can be asked for again.
    @MainActor
    func testFailedReply() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let character = UIDevice.current.userInterfaceIdiom == .pad ? "Juniper" : "Tomo"
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", character)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 200), "The chats of the test SillyTavern did not appear. On screen: \(visibleText(app))")
        row.tap()
        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)

        // The mock model refuses this one the first time.
        composer.tap()
        composer.typeText("Turn me down.")
        app.buttons["send"].tap()
        XCTAssertTrue(webText(app, ["No reply came back"]).waitForExistence(timeout: 30), "The chat does not say that the reply failed. On screen: \(visibleText(app))")
        XCTAssertTrue(webText(app, ["wants a break"]).exists, "The chat does not say why.")
        XCTAssertFalse(app.buttons["Get a reply"].exists, "The dock offers what the chat offers already.")
        // What is typed meanwhile must not go along.
        composer.tap()
        composer.typeText("Later")
        keepScreenshot(app, "Failed reply")
        let tryAgain = app.webViews.buttons["Try again"].firstMatch
        assertInView(tryAgain, above: composer, "The end of the chat is behind the dock or the keyboard.")
        tryAgain.tap()
        let newSwipe = app.buttons["New swipe"]
        XCTAssertTrue(newSwipe.waitForExistence(timeout: 30), "No reply came after another try. On screen: \(visibleText(app))")
        waitUntil(app.buttons["send"], "label == 'Send'", timeout: 60)
        XCTAssertFalse(webText(app, ["No reply came back"]).exists, "The error stayed after the reply came.")
        XCTAssertEqual(composer.value as? String, "Later", "The draft did not stay.")

        // The mock model answers this one after ten seconds, so it can be stopped.
        composer.tap()
        composer.typeText(" take a breath.")
        app.buttons["send"].tap()
        waitUntil(app.buttons["send"], "label == 'Stop'", timeout: 30)
        app.buttons["send"].tap()
        let ask = app.buttons["Get a reply"]
        XCTAssertTrue(ask.waitForExistence(timeout: 30), "A stopped reply can't be asked for again. On screen: \(visibleText(app))")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'aborted'")).firstMatch.exists, "Stopping a reply is no error to tell about.")
        keepScreenshot(app, "Stopped reply")
        ask.tap()
        XCTAssertTrue(newSwipe.waitForExistence(timeout: 60), "No reply came after asking for it. On screen: \(visibleText(app))")
        XCTAssertFalse(ask.exists)
    }

    /// A group chat: Who answers next picks a member, the dock shows the choice, and a sent message
    /// gets a reply. Which member answered is SillyTavern's part, checked in its own tests.
    @MainActor
    func testGroupSpeakerChoice() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let pad = UIDevice.current.userInterfaceIdiom == .pad
        let group = pad ? "Late Night Crew" : "The Ember Road Company"
        let member = pad ? "Juniper" : "Sister Ilse"
        let message = pad ? "Anyone still up?" : "What lies ahead on the road?"
        let replyHints = pad ? ["Course corrected", "ran the numbers"] : ["toll wall", "Hmph", "bell"]

        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", group)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 200), "The group chat did not appear.")
        row.tap()

        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)

        let chip = app.buttons["Who answers next: Auto"]
        XCTAssertTrue(chip.waitForExistence(timeout: 20))
        chip.tap()
        // The sheet's row, not a row in the iPad's chat list behind it.
        let choice = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", member, "Answers your messages")).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 10))
        keepScreenshot(app, "Who answers next")
        choice.tap()

        let firstName = member.split(separator: " ").first.map(String.init) ?? member
        XCTAssertTrue(app.buttons["Who answers next: \(firstName)"].waitForExistence(timeout: 10), "The dock does not show the chosen member.")

        composer.tap()
        composer.typeText(message)
        app.buttons["send"].tap()
        XCTAssertTrue(webText(app, [message]).waitForExistence(timeout: 30), "The sent message did not reach the transcript.")
        XCTAssertTrue(webText(app, replyHints).waitForExistence(timeout: 60), "No reply streamed into the transcript.")
        waitUntil(app.buttons["send"], "label == 'Send'", timeout: 60)
        XCTAssertTrue(app.buttons["Who answers next: \(firstName)"].exists, "The choice did not hold after sending.")
        keepScreenshot(app, "Group conversation")
    }

    /// A character with expression sprites: the stage shows the sprite SillyTavern's Character Expressions
    /// picked and names the expression. The fixture gives Mirelle three sprites and a fallback of joy.
    @MainActor
    func testExpressionSpriteOnStage() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Mirelle Vance")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 200), "Mirelle's chat did not appear.")
        row.tap()

        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)

        let stage = app.descendants(matching: .any).matching(identifier: "stage").firstMatch
        if !stage.waitForExistence(timeout: 3) {
            // Beside the chat where there is room, above it on a phone.
            app.buttons.matching(NSPredicate(format: "label IN {'Show the character', 'Show or hide the character stage'}")).firstMatch.tap()
        }
        XCTAssertTrue(stage.waitForExistence(timeout: 10), "The character stage did not open.")
        waitUntil(stage, "label CONTAINS 'joy'", timeout: 30)
        keepScreenshot(app, "Expression sprite")
    }

    /// SillyTavern's popups: the app draws a plain one and gives the answer back, and what a command writes into
    /// SillyTavern's chat box is the app's draft. A popup with a picture stays the page's and is shown over the
    /// chat list, where the page itself isn't on screen.
    @MainActor
    func testPopups() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let character = UIDevice.current.userInterfaceIdiom == .pad ? "Juniper" : "Tomo"
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", character)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 200), "The chats of the test SillyTavern did not appear.")
        row.tap()
        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)

        composer.tap()
        composer.typeText("/input rows=1 Where to? | /setinput {{pipe}}")
        app.buttons["send"].tap()
        let field = app.descendants(matching: .any).matching(identifier: "popup-field").firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 20), "The app did not draw the question. On screen: \(visibleText(app))")
        XCTAssertTrue(app.staticTexts["Where to?"].exists)
        field.tap()
        field.typeText("The harbour")
        keepScreenshot(app, "Popup")
        app.buttons.matching(NSPredicate(format: "identifier == 'popup-button' AND label ==[c] 'OK'")).firstMatch.tap()
        waitUntil(composer, "value == 'The harbour'", timeout: 20)
        XCTAssertFalse(field.exists, "The answered question is still there.")

        composer.tap()
        composer.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 40))
        composer.typeText("/delay 4000 | /popup <img src=img/ai4.png>")
        app.buttons["send"].tap()
        if UIDevice.current.userInterfaceIdiom != .pad {
            app.buttons["Back to Chats"].tap()
        }
        let close = app.buttons["popup-close"]
        if UIDevice.current.userInterfaceIdiom == .pad {
            // Beside the list the chat stays on screen, and the page shows its popup there.
            let ok = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] 'OK'")).firstMatch
            XCTAssertTrue(ok.waitForExistence(timeout: 20), "The page did not show its popup.")
            assertInView(ok, above: composer, "The page's popup is behind the dock.")
            XCTAssertEqual(ok.frame.midX, app.webViews.firstMatch.frame.midX, accuracy: 12, "The page's popup is not in the middle of the chat.")
            keepScreenshot(app, "Popup of the page")
        } else {
            XCTAssertTrue(close.waitForExistence(timeout: 20), "The page's popup did not come to the chat list. On screen: \(visibleText(app))")
            keepScreenshot(app, "Popup of the page")
            close.tap()
            waitUntil(close, "exists == false", timeout: 10)
            XCTAssertTrue(row.waitForExistence(timeout: 10))
        }
    }

    /// Buttons of SillyTavern's own extensions, which the app knows nothing about: a submenu, a panel of the page,
    /// and the rows in a message's menu.
    @MainActor
    func testExtensionButtons() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let character = UIDevice.current.userInterfaceIdiom == .pad ? "Juniper" : "Tomo"
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", character)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 200), "The chats of the test SillyTavern did not appear.")
        row.tap()
        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)

        @MainActor func action(_ label: String) -> XCUIElement {
            app.buttons.matching(NSPredicate(format: "identifier == 'extension-action' AND label == %@", label)).firstMatch
        }

        app.buttons["Add and open: attachments, tools and SillyTavern"].tap()
        XCTAssertTrue(action("Generate Image").waitForExistence(timeout: 10), "No extension rows. On screen: \(visibleText(app))")
        app.swipeUp()
        keepScreenshot(app, "Extension rows")
        action("Generate Image").tap()
        XCTAssertTrue(action("Yourself").waitForExistence(timeout: 10), "No submenu. On screen: \(visibleText(app))")
        keepScreenshot(app, "Extension submenu")
        app.buttons["Back"].firstMatch.tap()

        XCTAssertTrue(action("Show Gallery").waitForExistence(timeout: 10))
        action("Show Gallery").tap()
        let bar = app.descendants(matching: .any).matching(identifier: "panel-bar").firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 20), "The Gallery did not open. On screen: \(visibleText(app))")
        XCTAssertTrue(composer.waitForNonExistence(timeout: 5), "The composer is still there over the Gallery.")
        keepScreenshot(app, "Extension panel")
        bar.buttons["Done"].tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "The chat did not come back.")

        // A message's own text, not its date, and away from the bars, which lie over the page at its edges.
        @MainActor func openMessageMenu() throws {
            let height = app.frame.height
            @MainActor func text() -> XCUIElement? {
                app.webViews.staticTexts.allElementsBoundByIndex.first {
                    $0.label.count > 12 && $0.label.range(of: #"\d{4} \d"#, options: .regularExpression) == nil
                        && $0.frame.midY > height * 0.25 && $0.frame.midY < height * 0.7 && $0.isHittable
                }
            }
            var message = text()
            // A picture can fill the screen.
            for _ in 0..<3 where message == nil {
                app.webViews.firstMatch.swipeDown()
                message = text()
            }
            try XCTUnwrap(message, "No message on screen.").press(forDuration: 1)
        }
        try openMessageMenu()
        XCTAssertTrue(action("Embed file or image").waitForExistence(timeout: 10), "No extension rows in the message menu. On screen: \(visibleText(app))")
        XCTAssertFalse(action("Copy").exists, "A button the app has itself is there twice.")
        keepScreenshot(app, "Message menu")

        // A picture, from the app's own menu into the chat. The page reports the progress, with a way to stop it.
        app.buttons["Copy"].firstMatch.tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 10))
        app.buttons["Add and open: attachments, tools and SillyTavern"].tap()
        XCTAssertTrue(action("Generate Image").waitForExistence(timeout: 10))
        app.swipeUp()
        action("Generate Image").tap()
        XCTAssertTrue(action("Raw Last Message").waitForExistence(timeout: 10))
        action("Raw Last Message").tap()
        XCTAssertTrue(webText(app, ["Generating an image"]).waitForExistence(timeout: 20), "No progress for the picture. On screen: \(visibleText(app))")
        keepScreenshot(app, "Picture in progress")
        waitForPicture(app)
        keepScreenshot(app, "Generated picture")

        // The test extension builds its row, menu and window itself, and listens for the end of a reply.
        composer.tap()
        composer.typeText("Is the lamp lit?")
        app.buttons["send"].tap()
        XCTAssertTrue(webText(app, ["Is the lamp lit?"]).waitForExistence(timeout: 30), "The sent message did not reach the transcript.")
        XCTAssertTrue(webText(app, UIDevice.current.userInterfaceIdiom == .pad ? ["Course corrected", "ran the numbers"] : ["bakery", "hear me out", "7pm", "funniest"]).waitForExistence(timeout: 60), "No reply streamed into the transcript.")
        waitUntil(app.buttons["send"], "label == 'Send'", timeout: 60)
        app.buttons["Add and open: attachments, tools and SillyTavern"].tap()
        XCTAssertTrue(action("Generate Image").waitForExistence(timeout: 10))
        app.swipeUp()
        XCTAssertTrue(action("Test tools").waitForExistence(timeout: 10), "No row for a button below the chat box. On screen: \(visibleText(app))")
        action("Test tools").tap()
        XCTAssertTrue(action("Open window").waitForExistence(timeout: 10), "The extension's own menu did not become a submenu. On screen: \(visibleText(app))")
        action("Open window").tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 20), "The extension's own window did not open. On screen: \(visibleText(app))")
        XCTAssertTrue(bar.staticTexts["Test window"].exists, "The window has no title. On screen: \(visibleText(app))")
        XCTAssertTrue(webText(app, ["A reply has ended."]).waitForExistence(timeout: 10), "The extension did not hear that the reply ended.")
        keepScreenshot(app, "Extension window")
        bar.buttons["Done"].tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "The chat did not come back from the window.")

        // A menu that loads first comes up by itself, once the sheet is gone.
        app.buttons["Add and open: attachments, tools and SillyTavern"].tap()
        XCTAssertTrue(action("Generate Image").waitForExistence(timeout: 10))
        app.swipeUp()
        action("Test tools").tap()
        XCTAssertTrue(action("Load a menu").waitForExistence(timeout: 10))
        action("Load a menu").tap()
        XCTAssertTrue(action("Loaded entry").waitForExistence(timeout: 10), "The menu that loads first did not come up. On screen: \(visibleText(app))")
        action("Loaded entry").tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 20), "The loaded entry did not open its window. On screen: \(visibleText(app))")
        bar.buttons["Done"].tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "The chat did not come back from the loaded entry.")

        // What an extension keeps in view: one line below the header, which unfolds to all, and a tap there uses it.
        app.buttons["Add and open: attachments, tools and SillyTavern"].tap()
        XCTAssertTrue(action("Generate Image").waitForExistence(timeout: 10))
        app.swipeUp()
        action("Test tools").tap()
        XCTAssertTrue(action("Keep in view").waitForExistence(timeout: 10))
        action("Keep in view").tap()
        let folded = app.buttons["Test task: Fill the lamp, and 1 more"]
        XCTAssertTrue(folded.waitForExistence(timeout: 10), "No line below the header. On screen: \(visibleText(app))")
        waitUntil(folded, "isHittable == true", timeout: 10)
        keepScreenshot(app, "Status line")
        folded.tap()
        let task = app.buttons["Test task: Fill the lamp"]
        XCTAssertTrue(task.waitForExistence(timeout: 10), "The lines did not unfold. On screen: \(visibleText(app))")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Test clock: Day 3, storm from the north-west'")).firstMatch.exists, "The second line is missing.")
        keepScreenshot(app, "Status lines unfolded")
        task.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 20), "The line did not open its window. On screen: \(visibleText(app))")
        bar.buttons["Done"].tap()
        XCTAssertTrue(folded.waitForExistence(timeout: 10), "The line did not come back with the chat.")

        // The example of the guide for extension authors: a button on a message, a question the app draws, a line
        // below the header, and a popup of the page.
        try openMessageMenu()
        XCTAssertTrue(action("Add to journal").waitForExistence(timeout: 10), "The example's button is missing. On screen: \(visibleText(app))")
        action("Add to journal").tap()
        let question = app.descendants(matching: .any).matching(identifier: "popup-field").firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 10), "The app did not draw the example's question. On screen: \(visibleText(app))")
        keepScreenshot(app, "Example question")
        app.buttons.matching(NSPredicate(format: "identifier == 'popup-button' AND label == 'Save'")).firstMatch.tap()
        let three = app.buttons["Test task: Fill the lamp, and 2 more"]
        XCTAssertTrue(three.waitForExistence(timeout: 10), "The note is not in view. On screen: \(visibleText(app))")
        waitUntil(three, "isHittable == true", timeout: 10)
        three.tap()
        let note = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Story Journal: '")).firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 10), "The note has no line. On screen: \(visibleText(app))")
        note.tap()
        XCTAssertTrue(app.webViews.buttons["Remove note"].waitForExistence(timeout: 10), "The notes did not open. On screen: \(visibleText(app))")
        keepScreenshot(app, "Example notes")
    }

    /// Personas: Kestrel has two connected, so SillyTavern asks which one, and the app puts the question.
    /// The answer is remembered for the chat, and the persona page changes SillyTavern's locks.
    @MainActor
    func testPersonaQuestionAndLocks() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Kestrel")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 200), "Kestrel's chat did not appear.")
        row.tap()

        let choice = app.buttons.matching(NSPredicate(format: "identifier == 'persona-choice' AND label CONTAINS 'Ser Halden'")).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 30), "The app did not ask which persona to use. On screen: \(visibleText(app))")
        keepScreenshot(app, "Which persona")
        choice.tap()

        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)

        app.buttons["chat-title"].tap()
        let you = app.buttons["persona"]
        XCTAssertTrue(you.waitForExistence(timeout: 10))
        you.tap()
        let current = app.descendants(matching: .any).matching(identifier: "persona-current").firstMatch
        XCTAssertTrue(current.waitForExistence(timeout: 10))
        waitUntil(current, "label CONTAINS 'Ser Halden' AND label CONTAINS 'Locked to this chat'", timeout: 10)
        keepScreenshot(app, "Persona")

        // Without the chat's lock, the connection to Kestrel is the reason.
        app.descendants(matching: .any).matching(identifier: "persona-lock-chat").firstMatch.tap()
        waitUntil(current, "label CONTAINS 'Connected to Kestrel'", timeout: 10)
        app.descendants(matching: .any).matching(identifier: "persona-lock-character").firstMatch.tap()
        waitUntil(current, "label CONTAINS 'Only for now. Sam is back'", timeout: 10)
        keepScreenshot(app, "Persona for now")
    }

    /// A reply that takes longer than iOS lets the app run in the background: iOS waits for it, the app says that
    /// it's ready, and the notification opens the chat with the whole reply.
    @MainActor
    func testReplyNotification() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        executionTimeAllowance = 540
        let app = XCUIApplication()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let character = UIDevice.current.userInterfaceIdiom == .pad ? "Juniper" : "Tomo"
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", character)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 200), "The chats of the test SillyTavern did not appear. On screen: \(visibleText(app))")
        row.tap()
        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)
        composer.tap()
        // The mock model answers this one after 100 seconds.
        composer.typeText("Take your time.")
        app.buttons["send"].tap()
        waitUntil(app.buttons["send"], "label == 'Stop'", timeout: 30)

        // Back from the first time away during a reply, the app asks for permission.
        leave(app)
        app.activate()
        let allow = springboard.buttons["Allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 30), "The app did not ask to send notifications.")
        allow.tap()
        waitUntil(app.buttons["send"], "label == 'Stop'", timeout: 10)

        leave(app)
        openNotification([], "The reply is ready.", within: 150)

        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        XCTAssertTrue(webText(app, ["worth the wait"]).waitForExistence(timeout: 90), "The reply is not in the chat. On screen: \(visibleText(app))")
        waitUntil(app.buttons["send"], "label == 'Send'", timeout: 30)
        Thread.sleep(forTimeInterval: 2)
        keepScreenshot(app, "Reply after a notification")
        // The reply is longer than the screen, and the notification leads to its beginning.
        assertBeginsAtTheTop(webText(app, ["worth the wait"]), in: app)
    }

    /// Work that goes on while the app is away, each part longer than iOS lets an app run in the background: a picture,
    /// and a group in which the second member's reply can only be asked for once the first one is there.
    /// Runs after the reply test, which answers iOS's question about notifications.
    @MainActor
    func testUnattendedPictureAndGroup() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        executionTimeAllowance = 600
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()

        let group = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Late Night Crew")).firstMatch
        XCTAssertTrue(group.waitForExistence(timeout: 200), "The group chat did not appear. On screen: \(visibleText(app))")
        group.tap()
        let composer = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 30))
        waitUntil(composer, "isEnabled == true", timeout: 60)

        // Both answer, as both are named. The mock model takes a minute for each.
        composer.tap()
        composer.typeText("Tomo and Juniper, take a minute.")
        app.buttons["send"].tap()
        waitUntil(app.buttons["send"], "label == 'Stop'", timeout: 30)
        leave(app)
        openNotification(["Juniper"], "The reply is ready.", within: 200)
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        XCTAssertTrue(webText(app, ["worth the wait"]).waitForExistence(timeout: 90), "The replies are not in the chat. On screen: \(visibleText(app))")
        waitUntil(app.buttons["send"], "label == 'Send'", timeout: 30)
        keepScreenshot(app, "Group after a notification")

        composer.tap()
        composer.typeText("/imagine a lamp, take a minute")
        app.buttons["send"].tap()
        XCTAssertTrue(webText(app, ["Generating an image"]).waitForExistence(timeout: 30), "No progress for the picture. On screen: \(visibleText(app))")
        leave(app)
        openNotification([], "The picture is ready.", within: 120)
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        waitForPicture(app)
        keepScreenshot(app, "Picture after a notification")
    }

    /// The page has to know how much of it the dock and the keyboard cover, so the end of the chat stays above them.
    /// Elements of a page count as hittable behind them, and a tap there goes to a key.
    @MainActor
    private func assertInView(_ element: XCUIElement, above dock: XCUIElement, _ message: String) {
        let deadline = Date().addingTimeInterval(5)
        while element.frame.maxY > dock.frame.minY, Date() < deadline { Thread.sleep(forTimeInterval: 0.3) }
        XCTAssertLessThanOrEqual(element.frame.maxY, dock.frame.minY, message)
    }

    /// The chat was opened at this reply, which is longer than the screen, so it begins right below the header.
    @MainActor
    private func assertBeginsAtTheTop(_ beginning: XCUIElement, in app: XCUIApplication) {
        let frame = beginning.frame, header = app.buttons["chat-title"].frame
        XCTAssertTrue(frame.minY > header.minY && frame.maxY < app.windows.firstMatch.frame.midY, "The reply does not begin at the top. It begins at \(frame), and the header is at \(header).")
    }

    /// The ways out of the app, best first. The iPhone Duo's simulator ignores the Home button, and opening
    /// another app leaves this one just the same. What doesn't work is dropped, so it costs time only once.
    private enum Exit: String { case homeButton, homeScreen, settingsApp }
    private var exits: [Exit] = [.homeButton, .homeScreen, .settingsApp]

    /// A character card opened with the app, as Files does it: SillyTavern imports it and the app shows the character.
    @MainActor
    func testOpenCharacterCard() throws {
        let server = try XCTUnwrap(serverURL, "Set ST_SERVER_URL to a test SillyTavern to run the connected journey.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-STServerURL", server]
        app.launch()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Mirelle Vance")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 200), "The chats of the test SillyTavern did not appear.")

        // Phone and iPad can run against one server, so each brings its own character.
        let name = UIDevice.current.userInterfaceIdiom == .pad ? "Oriel Pad" : "Oriel Phone"
        let card: [String: Any] = [
            "spec": "chara_card_v2", "spec_version": "2.0",
            "data": ["name": name, "first_mes": "The lamp is lit.", "creator_notes": "Keeps the lighthouse.", "tags": [String]()] as [String: Any],
        ]
        let file = FileManager.default.temporaryDirectory.appending(path: "oriel.json")
        try JSONSerialization.data(withJSONObject: card).write(to: file)
        app.open(file)

        XCTAssertTrue(app.staticTexts["Keeps the lighthouse."].waitForExistence(timeout: 200), "The opened character card did not show its character. On screen: \(visibleText(app))")
        XCTAssertTrue(app.staticTexts[name].exists)
        keepScreenshot(app, "Opened character card")
    }

    /// A generated picture in the chat.
    @MainActor
    private func waitForPicture(_ app: XCUIApplication) {
        let picture = NSPredicate { app, _ in
            // Avatars are pictures as well, but small.
            (app as? XCUIApplication)?.webViews.images.allElementsBoundByIndex.contains { $0.frame.width > 150 } ?? false
        }
        let arrived = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: picture, object: app)], timeout: 60)
        XCTAssertEqual(arrived, .completed, "The picture did not arrive. On screen: \(visibleText(app))")
    }

    /// Taps the notification with these words, or fails.
    @MainActor
    private func openNotification(_ names: [String], _ words: String, within seconds: TimeInterval) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        // Depending on where it shows, its lines are separate texts or one label.
        let body = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        let wanted = names.map { springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", $0)).firstMatch } + [body]
        @MainActor func shows(within seconds: TimeInterval) -> Bool {
            let expectations = wanted.map { XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true"), object: $0) }
            return XCTWaiter.wait(for: expectations, timeout: seconds) == .completed
        }
        var shown = shows(within: seconds)
        if !shown {
            // A busy runner can miss the few seconds it shows. It is still in Notification Center.
            let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0))
            top.press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.8)))
            shown = shows(within: 20)
        }
        XCTAssertTrue(shown, "No notification said \(names.joined(separator: ", ")) “\(words)”. On screen: \(visibleText(springboard))")
        (wanted.first ?? body).tap()
    }

    @MainActor
    private func leave(_ app: XCUIApplication) {
        let left = NSPredicate { app, _ in
            let state = (app as? XCUIApplication)?.state
            return state == .runningBackground || state == .runningBackgroundSuspended
        }
        while let exit = exits.first {
            switch exit {
            case .homeButton: XCUIDevice.shared.press(.home)
            case .homeScreen: XCUIApplication(bundleIdentifier: "com.apple.springboard").activate()
            case .settingsApp: XCUIApplication(bundleIdentifier: "com.apple.Preferences").activate()
            }
            if XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: left, object: app)], timeout: 10) == .completed {
                print("Left the app by \(exit.rawValue)")
                return
            }
            exits.removeFirst()
        }
        XCTFail("Nothing left the app. Its state is \(app.state.rawValue) (1 not running, 2 suspended, 3 background, 4 foreground).")
    }

    /// Text inside the SillyTavern page containing any of the given snippets.
    @MainActor
    private func webText(_ app: XCUIApplication, _ snippets: [String]) -> XCUIElement {
        let any = NSCompoundPredicate(orPredicateWithSubpredicates: snippets.map {
            NSPredicate(format: "label CONTAINS[c] %@", $0)
        })
        return app.webViews.descendants(matching: .staticText).matching(any).firstMatch
    }

    @MainActor
    private func waitUntil(_ element: XCUIElement, _ condition: String, timeout: TimeInterval) {
        let met = expectation(for: NSPredicate(format: condition), evaluatedWith: element)
        wait(for: [met], timeout: timeout)
    }

    @MainActor
    private func keepScreenshot(_ app: XCUIApplication, _ name: String) {
        let device = UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
        // A picture of the app alone is cut off while the device is turned.
        let shot = if isPosed, let photo = try? askPoseHelper([URLQueryItem(name: "photo", value: "")]), photo.problem == nil {
            XCTAttachment(data: photo.answer, uniformTypeIdentifier: "public.png")
        } else {
            XCTAttachment(screenshot: XCUIDevice.shared.orientation.isLandscape ? XCUIScreen.main.screenshot() : app.screenshot())
        }
        shot.name = "\(device) · \(name)"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
