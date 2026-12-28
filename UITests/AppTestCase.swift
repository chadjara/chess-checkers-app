import XCTest

/// Drives the real interface and takes screenshots.
@MainActor
class AppTestCase: XCTestCase {
    let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    /// Launches with only the given saved games, written as slot, start, and moves.
    func launch(chess: (String, [String])? = nil, checkers: (String, [String])? = nil, ranked: [String: Any]? = nil) throws {
        var saves: [String: Any] = [:]
        for (kind, game) in [("chess", chess), ("checkers", checkers)] {
            guard let game else { continue }
            saves["\(kind)-two-player"] = [
                "version": 1, "kind": kind, "start": game.0, "moves": game.1,
            ] as [String: Any]
        }
        if let ranked { saves["chess-ranked"] = ranked }
        let json = try JSONSerialization.data(withJSONObject: saves)
        app.launchEnvironment["TEST_SAVES"] = String(decoding: json, as: UTF8.self)
        app.launch()
    }

    func tap(_ identifier: String) {
        let button = app.buttons[identifier].firstMatch
        if !button.waitForExistence(timeout: 20) {
            // It may be further down the screen.
            app.swipeUp()
        }
        XCTAssertTrue(button.waitForExistence(timeout: 20), "Missing \(identifier)")
        button.tap()
    }

    /// Starts a new game for two players.
    func startTwoPlayers(_ kind: String) {
        tap("new-\(kind)")
        tap("Two players")
        tap("start-game")
    }

    /// Finds the text panel in lessons, puzzles, and hints.
    func expectPanel(_ text: String, line: UInt = #line) {
        let panel = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 30), "Missing text: \(text)", line: line)
    }

    func square(_ name: String) -> XCUIElement { app.buttons["square-\(name)"] }

    func play(_ squares: String...) {
        for name in squares { tap("square-\(name)") }
    }

    func expect(_ name: String, _ content: String, line: UInt = #line) {
        expect(square(name), "label", "\(name), \(content)", line: line)
    }

    func expectStatus(_ text: String, line: UInt = #line) {
        expect(app.staticTexts["status"], "label", text, line: line)
    }

    func expect(_ element: XCUIElement, _ key: String, _ value: String, line: UInt) {
        let matches = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "\(key) == %@", value), object: element)
        // The simulators for tests can take most of a minute to show a new screen.
        let result = XCTWaiter().wait(for: [matches], timeout: 60)
        let found = element.exists ? element.label : "nothing"
        XCTAssertEqual(result, .completed, "Expected \(value), found \(found)", line: line)
    }

    func screenshot(_ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] else { return }
        // Let animations finish first.
        Thread.sleep(forTimeInterval: 0.8)
        let device = UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
        let file = URL(fileURLWithPath: folder).appendingPathComponent("\(device)-\(name).png")
        // Pictures are for people to look at. A slow machine that cannot take one
        // says nothing about the app, so that alone does not fail the test.
        let options = XCTExpectedFailure.Options()
        options.isStrict = false
        try XCTExpectFailure("The simulator was too slow to take a picture", options: options) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
        }
    }
}
