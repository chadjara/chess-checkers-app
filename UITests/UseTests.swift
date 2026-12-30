import XCTest

/// Plays every new position in the training ground: judge it, then prove it
/// against the computer.
final class UseTests: AppTestCase {
    private struct Lesson: Decodable {
        struct Use: Decodable {
            var chances: [Chance]
            var finish: String
        }
        struct Chance: Decodable {
            struct Win: Decodable {
                var turns: Int
                var hint: String
                var note: String
            }
            struct Trap: Decodable {
                var note: String
            }
            var question: String
            var win: Win?
            var trap: Trap?
        }
        var id: String
        var game: String
        var use: Use
    }

    /// The player's moves in each position that works. The computer always
    /// chooses the same defense, so the same moves always win.
    private static let winningMoves: [String: [[String]]] = [
        "fools-mate": [["d8h4"], ["d8h4"]],
        "scholars-mate": [["f3f7"], ["f6f2"]],
        "back-rank": [["e2e8", "e1e8"], ["d8d1", "d1e1"]],
        "smothered-mate": [["e4f2"], ["b3g8", "h6f7"], ["f7h6", "b3g8", "h6f7"]],
        "legals-mate": [["f3e5", "d1g4"], ["c4f7", "c3d5"], ["f3e5", "d1h5"]],
        "opera-game": [["b3b8", "d1d8"], ["d3d8", "d2g5", "g5d8"]],
        "two-for-one": [["6-9", "1x10x17x26"], ["15-18", "10x19x28"]],
        "set-a-trap": [["18-14", "25-22", "30x23x14x7"], ["19-16", "27-24", "31x24x15x8"]],
        "breakthrough": [["11-7", "14x7", "7-3"], ["16-11", "14x7", "7-3"], ["19-16", "16x7", "7-3"]],
        "back-row": [["2-7", "1x10"], ["1-5", "2x9"]],
        "two-kings": [["23-26", "26-22", "22x31"], ["9-14", "14-18", "18-22", "22x31"]],
    ]

    func testEveryChessChance() throws { try playChances(of: "chess") }
    func testEveryCheckersChance() throws { try playChances(of: "checkers") }

    private func playChances(of game: String) throws {
        let lessons = try resource("lessons", as: [Lesson].self).filter { $0.game == game }
        XCTAssertFalse(lessons.isEmpty)
        try launch()
        tap("open-training")
        for lesson in lessons {
            open(lesson.id)
            var wins = Self.winningMoves[lesson.id]!
            for (index, chance) in lesson.use.chances.enumerated() {
                expectPanel(chance.question)
                // Misjudge the last one, to see that it is explained.
                let isRight = index < lesson.use.chances.count - 1
                tap((chance.win != nil) == isRight ? "use-yes" : "use-no")
                if let win = chance.win {
                    if !isRight { expectPanel(win.hint) }
                    for (played, move) in wins.removeFirst().enumerated() {
                        expectTurnsLeft(win.turns - played)
                        play(move: move)
                    }
                }
                expectPanel(chance.win?.note ?? chance.trap!.note)
                tap("next")
            }
            expectPanel("You judged \(lesson.use.chances.count - 1) of \(lesson.use.chances.count) correctly")
            expectPanel(lesson.use.finish)
            print("Test Case chances passed: \(lesson.id)")
            app.navigationBars.buttons.firstMatch.tap()
        }
    }

    func testUsingAPlay() throws {
        try launch()
        tap("open-training")
        open("back-rank")
        expectPanel("Position 1 of 4")
        try screenshot("41-use-judge")
        tap("use-yes")
        expectTurnsLeft(2)
        // A move that lets the king get away is explained, and can be taken back.
        play("a3", "a4")
        expectPanel("Not quite")
        try screenshot("42-use-mistake")
        tap("Try again")
        XCTAssertTrue(app.buttons["Show me"].firstMatch.waitForExistence(timeout: 30))
        play("e2", "e8")
        expectTurnsLeft(1)
        try screenshot("43-use-reply")
        play("e1", "e8")
        expectPanel("You did it")
        tap("next")
        // This one is a trap.
        expectPanel("Position 2 of 4")
        tap("use-yes")
        expectPanel("Why it fails")
        expect("d8", "Black bishop")
        try screenshot("44-use-trap")
        tap("main-menu")
        XCTAssertTrue(app.buttons["new-chess"].waitForExistence(timeout: 30))
    }

    private func open(_ lesson: String) {
        let button = app.buttons["use-\(lesson)"]
        _ = app.buttons["use-fools-mate"].waitForExistence(timeout: 30)
        for _ in 0..<8 where !(button.exists && button.isHittable) { app.swipeUp() }
        tap("use-\(lesson)")
    }

    private func expectTurnsLeft(_ turns: Int) {
        expectPanel(turns == 1 ? " now" : "within \(turns) moves")
    }
}
