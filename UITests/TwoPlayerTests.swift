import XCTest

/// Plays both games through the real interface and takes screenshots.
@MainActor
final class TwoPlayerTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        XCUIDevice.shared.appearance = .light
    }

    // MARK: Helpers

    /// Launches with only the given saved games, written as slot, start, and moves.
    private func launch(chess: (String, [String])? = nil, checkers: (String, [String])? = nil) throws {
        var saves: [String: Any] = [:]
        for (kind, game) in [("chess", chess), ("checkers", checkers)] {
            guard let game else { continue }
            saves["\(kind)-two-player"] = [
                "version": 1, "kind": kind, "start": game.0, "moves": game.1,
            ] as [String: Any]
        }
        let json = try JSONSerialization.data(withJSONObject: saves)
        app.launchEnvironment["TEST_SAVES"] = String(decoding: json, as: UTF8.self)
        app.launch()
    }

    private func tap(_ identifier: String) {
        let button = app.buttons[identifier].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "Missing \(identifier)")
        button.tap()
    }

    private func square(_ name: String) -> XCUIElement { app.buttons["square-\(name)"] }

    private func play(_ squares: String...) {
        for name in squares { tap("square-\(name)") }
    }

    private func expect(_ name: String, _ content: String, line: UInt = #line) {
        expect(square(name), "label", "\(name), \(content)", line: line)
    }

    private func expectStatus(_ text: String, line: UInt = #line) {
        expect(app.staticTexts["status"], "label", text, line: line)
    }

    private func expect(_ element: XCUIElement, _ key: String, _ value: String, line: UInt) {
        let matches = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "\(key) == %@", value), object: element)
        let result = XCTWaiter().wait(for: [matches], timeout: 8)
        let found = element.exists ? element.label : "nothing"
        XCTAssertEqual(result, .completed, "Expected \(value), found \(found)", line: line)
    }

    private func screenshot(_ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] else { return }
        // Let animations finish first.
        Thread.sleep(forTimeInterval: 0.8)
        let device = UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
        let file = URL(fileURLWithPath: folder).appendingPathComponent("\(device)-\(name).png")
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
    }

    // MARK: Chess

    func testChessByTapAndDragThenResume() throws {
        try launch()
        try screenshot("1-home")
        tap("new-chess")
        expectStatus("White to move")

        play("e2")
        XCTAssertEqual(square("e4").value as? String, "Can move here")
        XCTAssertEqual(square("e5").value as? String, "")
        try screenshot("2-chess-selected")
        play("e4")
        expect("e4", "White pawn")
        expect("e2", "empty")
        expectStatus("Black to move")

        square("d7").press(forDuration: 0.1, thenDragTo: square("d5"))
        expect("d5", "Black pawn")
        // Dropping on a square the piece cannot reach leaves it where it was.
        square("g1").press(forDuration: 0.1, thenDragTo: square("g5"))
        expect("g1", "White knight")
        expectStatus("White to move")

        play("e4", "d5")
        expect("d5", "White pawn")
        tap("Undo")
        expect("d5", "Black pawn")
        expect("e4", "White pawn")
        play("e4", "d5", "d8", "d5", "b1", "c3")
        try screenshot("3-chess-game")

        app.terminate()
        app.launchEnvironment["TEST_SAVES"] = nil
        app.launch()
        try screenshot("4-home-continue")
        tap("continue-chess")
        expect("d5", "Black queen")
        expect("c3", "White knight")
        expectStatus("Black to move")
        tap("Undo")
        expect("b1", "White knight")
    }

    func testChessCheckmateAndPromotion() throws {
        try launch(chess: ("7k/P5pp/8/8/8/8/8/K7 w - - 0 1", ["a1a2", "h8g8"]))
        tap("continue-chess")
        play("a7", "a8")
        XCTAssertTrue(app.buttons["promote-knight"].waitForExistence(timeout: 5))
        try screenshot("5-chess-promotion")
        tap("promote-queen")
        expect("a8", "White queen")
        expectStatus("Black is in check")
        try screenshot("6-chess-check")

        play("g8", "f7", "a8", "b7", "f7", "e6")
        expectStatus("White to move")
        tap("Resign")
        tap("White resigns")
        expectStatus("Black wins")
        try screenshot("7-chess-result")
        tap("Restart")
        expect("a7", "White pawn")
    }

    func testChessInDarkLandscapeWithTurningBoard() throws {
        try launch(chess: (
            "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "g8f6", "d2d4", "e5d4", "e1g1", "f6e4"]
        ))
        XCUIDevice.shared.appearance = .dark
        XCUIDevice.shared.orientation = .landscapeLeft
        tap("continue-chess")
        try screenshot("8-chess-landscape-dark")

        app.buttons["Options"].firstMatch.tap()
        let toggle = app.descendants(matching: .any)["Turn board after each move"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.tap()
        play("f1", "e1")
        expect("e1", "White rook")
        // Black's pieces are now at the bottom of the screen.
        let turned = XCTNSPredicateExpectation(
            predicate: NSPredicate { [app] _, _ in
                MainActor.assumeIsolated {
                    app.buttons["square-a8"].frame.midY > app.buttons["square-a1"].frame.midY
                }
            }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [turned], timeout: 8), .completed)
        play("d7", "d5")
        expect("d5", "Black pawn")
    }

    // MARK: Checkers

    func testCheckersMustJump() throws {
        try launch()
        tap("new-checkers")
        expect("11", "Dark piece")
        play("11", "15", "22", "18")
        expectStatus("Dark must jump")
        XCTAssertEqual(square("15").value as? String, "Can jump")
        try screenshot("9-checkers-must-jump")
        play("15", "22")
        expect("18", "empty")
        expectStatus("Light must jump")
    }

    func testCheckersBranchingJumpAndCrowning() throws {
        try launch(checkers: ("W:W15,22,23,32:B2,8,11", ["32-28"]))
        tap("continue-checkers")
        play("11", "18")
        XCTAssertEqual(square("25").value as? String, "Can move here")
        XCTAssertEqual(square("27").value as? String, "Can move here")
        try screenshot("10-checkers-branch")
        // Undo gives up an unfinished jump.
        tap("Undo")
        XCTAssertEqual(square("11").value as? String, "Can jump")
        play("11", "18", "27")
        expect("27", "Dark piece")
        expect("23", "empty")
        expect("22", "Light piece")
        play("22", "18", "27", "32")
        expect("32", "Dark king")
        try screenshot("11-checkers-crowned")
    }
}
