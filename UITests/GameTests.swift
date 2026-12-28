import XCTest

/// Plays both games between two people.
@MainActor
final class GameTests: AppTestCase {
    // MARK: Chess

    func testChessByTapAndDragThenResume() throws {
        try launch()
        try screenshot("1-home")
        startTwoPlayers("chess")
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
        tap("continue-chess-two-player")
        expect("d5", "Black queen")
        expect("c3", "White knight")
        expectStatus("Black to move")
        tap("Undo")
        expect("b1", "White knight")
    }

    func testChessCheckmateAndPromotion() throws {
        try launch(chess: ("7k/P5pp/8/8/8/8/8/K7 w - - 0 1", ["a1a2", "h8g8"]))
        tap("continue-chess-two-player")
        play("a7", "a8")
        XCTAssertTrue(app.buttons["promote-knight"].waitForExistence(timeout: 30))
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
        tap("Play again")
        expect("a7", "White pawn")
    }

    /// The build turns on dark mode in the simulator before running this test.
    func testChessInDarkLandscapeWithTurningBoard() throws {
        try launch(chess: (
            "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "g8f6", "d2d4", "e5d4", "e1g1", "f6e4"]
        ))
        XCUIDevice.shared.orientation = .landscapeLeft
        tap("continue-chess-two-player")
        try screenshot("8-chess-landscape-dark")

        app.buttons["Options"].firstMatch.tap()
        let toggle = app.descendants(matching: .any)["Turn board after each move"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 30))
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
        XCTAssertEqual(XCTWaiter().wait(for: [turned], timeout: 30), .completed)
        play("d7", "d5")
        expect("d5", "Black pawn")
    }

    // MARK: Checkers

    func testEveryLook() throws {
        let start = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
        for skin in ["heather", "walnut", "marble", "glacier", "atelier", "ink", "neon", "clockwork"] {
            app.launchArguments = ["-board", skin, "-pieces", skin]
            try launch(chess: (start, ["e2e4", "d7d5", "e4d5", "g8f6"]))
            tap("continue-chess-two-player")
            expectStatus("White to move")
            play("b1")
            Thread.sleep(forTimeInterval: 1)
            expectEvenBoard(skin)
            print("Test Case board passed: \(skin)")
            if skin == "ink" {
                app.buttons["picture-check"].tap()
                print("Test Case check passed: \(app.buttons["picture-check"].label)")
            }
            app.terminate()
        }
    }

    func testCheckersMustJump() throws {
        try launch()
        startTwoPlayers("checkers")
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
        tap("continue-checkers-two-player")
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
