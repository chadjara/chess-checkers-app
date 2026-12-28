import XCTest

/// Computer games, hints, settings, lessons, and puzzles.
@MainActor
final class FeatureTests: AppTestCase {
    func testPlayingTheComputerWithHintsAndUndo() throws {
        try launch()
        tap("new-chess")
        tap("level-2")
        try screenshot("12-new-game")
        tap("start-game")
        expectStatus("White to move")

        tap("Hint")
        XCTAssertTrue(app.descendants(matching: .any)["hint"].waitForExistence(timeout: 30))
        try screenshot("13-hint")
        tap("Close hint")

        play("e2", "e4")
        // The computer answers by itself, and then it is White's turn again.
        expectStatus("White to move")
        expect("e4", "White pawn")
        try screenshot("14-computer-replied")
        // Undo takes back both moves.
        tap("Undo")
        expect("e2", "White pawn")
        expectStatus("White to move")
        XCTAssertFalse(app.buttons["Undo"].firstMatch.isEnabled)

        play("d2", "d4")
        expectStatus("White to move")
        app.terminate()
        app.launchEnvironment["TEST_SAVES"] = nil
        app.launch()
        tap("continue-chess-computer")
        expect("d4", "White pawn")
        expectStatus("White to move")
    }

    func testSettingsChangeTheBoardAndAppearance() throws {
        try launch()
        tap("Settings")
        tap("Dark")
        tap("open-skins")
        tap("skin-walnut")
        try screenshot("15-skins-dark")
        tap("Done")
        try screenshot("26-home-dark")
        tap("Settings")
        tap("Light")
        // With the coach off, the light bulb is gone.
        // A tap while the colors are still changing can be lost.
        Thread.sleep(forTimeInterval: 2)
        let coach = app.switches["Coach"].firstMatch
        expect(coach, "value", "1", line: #line)
        coach.switches.firstMatch.tap()
        expect(coach, "value", "0", line: #line)
        try screenshot("16-settings-light")
        tap("Done")
        startTwoPlayers("checkers")
        XCTAssertTrue(app.buttons["Undo"].firstMatch.waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["Hint"].exists)

        // The look can also change during a game, and be mixed.
        tap("Options")
        tap("Boards and pieces")
        tap("skin-glacier")
        XCTAssertTrue(app.buttons["skin-glacier"].isSelected)
        for _ in 0..<4 where !app.buttons["pieces-clockwork"].isHittable { app.swipeUp() }
        tap("pieces-clockwork")
        XCTAssertTrue(app.buttons["pieces-clockwork"].isSelected)
        XCTAssertTrue(app.buttons["board-glacier"].isSelected)
        try screenshot("17-skins-mix")
        tap("Done")
        play("11", "15")
        expectStatus("Light to move")
        try screenshot("33-checkers-mixed")
    }

    func testMainMenuKeepsTheGame() throws {
        try launch()
        startTwoPlayers("chess")
        play("e2", "e4")
        expectStatus("Black to move")
        tap("main-menu")
        tap("continue-chess-two-player")
        expectStatus("Black to move")
        tap("main-menu")

        // It also works from deeper screens, in one step.
        tap("open-training")
        tap("learn-fools-mate")
        expectPanel("Pawn to e5")
        tap("main-menu")
        XCTAssertTrue(app.buttons["new-chess"].waitForExistence(timeout: 30))
        tap("open-campaign")
        tap("play-ranked")
        expectStatus("White to move")
        play("e2", "e4")
        tap("main-menu")
        XCTAssertTrue(app.buttons["continue-chess-ranked"].waitForExistence(timeout: 30))
    }

    func testLearningAndStoppingFoolsMate() throws {
        try launch()
        tap("open-training")
        try screenshot("18-training")
        tap("learn-fools-mate")
        expectPanel("Pawn to e5")
        try screenshot("19-lesson")
        XCUIDevice.shared.orientation = .landscapeLeft
        try screenshot("27-lesson-landscape")
        XCUIDevice.shared.orientation = .portrait
        // A legal move that is not the lesson's move is explained.
        play("a7", "a6")
        expectPanel("the lesson plays: Pawn to e5")
        tap("Try again")
        play("e7", "e5")
        expectPanel("Queen to h4")
        play("d8", "h4")
        expectPanel("White has no piece that can block")
        tap("next")
        expectPanel("Now from memory")
        waitUntilMoved("f2")
        play("e7", "e5")
        waitUntilMoved("g2")
        play("d8", "h4")
        expectPanel("Lesson learned")
        try screenshot("20-lesson-done")

        tap("open-stop")
        expectPanel("Spot the threat")
        play("a4")
        expectPanel("Not that square")
        play("h4")
        expectPanel("From h4 the queen would check")
        play("g2", "g4")
        expectPanel("That allows queen to h4")
        try screenshot("21-stop-mistake")
        tap("Try again")
        play("e2", "e4")
        expectPanel("The king can now step to e2")
    }

    func testHowToPlay() throws {
        try launch()
        try screenshot("34-home-guides")
        tap("open-guides")
        try screenshot("35-guides")
        tap("guide-chess-pawns")
        expectPanel("A pawn moves straight ahead")
        try screenshot("36-guide")
        // A legal move that is not the point gets a hint, and help is one tap away.
        play("e1", "d1")
        expectPanel("Move the pawn on e2 instead")
        tap("Try again")
        tap("Show me")
        play("e2", "e4")
        expectPanel("only on its first move")
        try screenshot("37-guide-done")
        tap("next")
        expectPanel("one square at a time")

        // A guide for checkers that starts by asking for a square.
        app.navigationBars.buttons.firstMatch.tap()
        tap("Checkers")
        tap("guide-checkers-board")
        tap("next")
        play("14")
        expectPanel("Not that square")
        play("15")
        expectPanel("That's 15")
        try screenshot("38-guide-checkers")
        tap("next")
        tap("next")
        expectPanel("Lesson learned")
        tap("Done")
        XCTAssertTrue(app.buttons["guide-checkers-board"].waitForExistence(timeout: 30))
        XCTAssertEqual(app.buttons["guide-checkers-board"].value as? String, "Finished")
        try screenshot("39-guides-checkers")
    }

    func testCampaignRatingAndChapters() throws {
        // A ranked game for chapter 1, one move from winning.
        try launch(ranked: [
            "version": 1, "kind": "chess", "start": "7k/5ppp/8/8/8/8/5PPP/3R2K1 b - - 0 1", "moves": ["h8g8"],
            "opponent": ["level": 1, "side": "second"],
            "ranked": ["id": UUID().uuidString, "chapter": "chess-chapter-1"],
        ])
        try screenshot("29-home-campaign")
        tap("open-campaign")
        expectStanding("Newcomer")
        expectStanding("Rating 300")
        try screenshot("30-campaign")

        tap("play-ranked")
        expectStatus("White to move")
        XCTAssertFalse(app.buttons["Undo"].exists)
        XCTAssertFalse(app.buttons["Hint"].exists)
        XCTAssertFalse(app.buttons["Restart"].exists)
        play("d1", "d8")
        expectStatus("White wins")
        expectPanel("Rating 364 (+64)")
        try screenshot("31-ranked-win")
        tap("finish-ranked")
        expectStanding("Rating 364")
        expectStanding("Won 1, drew 0, lost 0")
        XCTAssertEqual(app.buttons["chess-chapter-1-game"].value as? String, "Finished")

        // The next ranked game is played as Black, and resigning it costs points.
        tap("play-ranked")
        expectStatus("Black to move")
        tap("Resign")
        tap("Black resigns")
        expectStatus("White wins")
        tap("finish-ranked")
        expectStanding("Won 1, drew 0, lost 1")

        tap("chess-chapter-1-puzzles")
        expectPanel("Find checkmate in one move")
        play("f3", "f7")
        expectPanel("Solved")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Puzzles: 1 of 4 solved"].waitForExistence(timeout: 30))
        try screenshot("32-campaign-progress")
    }

    private func expectStanding(_ text: String, line: UInt = #line) {
        let standing = app.descendants(matching: .any).matching(identifier: "standing")
            .matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        XCTAssertTrue(standing.waitForExistence(timeout: 30), "Missing \(text)", line: line)
    }

    func testSolvingAPuzzle() throws {
        try launch()
        tap("open-puzzles")
        try screenshot("22-puzzles")
        tap("puzzle-chess-easy-1")
        expectPanel("Find checkmate in one move")
        tap("Hint")
        XCTAssertEqual(square("f3").value as? String, "Highlighted")
        play("f3", "f7")
        expectPanel("Solved")
        try screenshot("23-puzzle-solved")
        tap("Next puzzle")
        expectPanel("Your move")
        app.navigationBars.buttons.firstMatch.tap()
        let solved = app.buttons["puzzle-chess-easy-1"]
        XCTAssertTrue(solved.waitForExistence(timeout: 30))
        XCTAssertEqual(solved.value as? String, "Solved")
    }

    func testVeryLargeTextAndAccessibility() throws {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        try launch(chess: ("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", ["e2e4", "e7e5"]))
        try screenshot("24-large-text-home")
        tap("continue-chess-two-player")
        try screenshot("25-large-text-game")
        XCUIDevice.shared.orientation = .landscapeLeft
        try screenshot("28-large-text-landscape")
        XCUIDevice.shared.orientation = .portrait
        app.terminate()

        app.launchArguments = []
        try launch(chess: ("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", ["e2e4", "e7e5"]))
        let checks: XCUIAccessibilityAuditType = [.sufficientElementDescription, .trait, .hitRegion]
        try app.performAccessibilityAudit(for: checks)
        tap("continue-chess-two-player")
        expectStatus("White to move")
        try app.performAccessibilityAudit(for: checks)
    }

    /// Waits for the other side to move a piece away from a square.
    private func waitUntilMoved(_ name: String, line: UInt = #line) {
        expect(name, "empty", line: line)
    }
}
