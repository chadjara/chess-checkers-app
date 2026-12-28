import XCTest

/// Plays every step of every guide, reading the steps from the app's own file.
final class GuideTests: AppTestCase {
    private struct Guide: Decodable {
        struct Step: Decodable {
            struct Task: Decodable {
                var tap: String?
                var moves: [String]?
                var done: String
            }
            var text: String
            var task: Task?
        }
        var id: String
        var game: String
        var steps: [Step]
        var finish: String
    }

    func testEveryChessGuide() throws { try playGuides("chess") }
    func testEveryCheckersGuide() throws { try playGuides("checkers") }

    private func playGuides(_ game: String) throws {
        let all = try resource("guides", as: [Guide].self)
        let guides = all.filter { $0.game == game }
        XCTAssertFalse(guides.isEmpty)
        try launch()
        tap("open-guides")
        if game == "checkers" { tap("Checkers") }
        tap("guide-\(guides[0].id)")
        for guide in guides {
            for step in guide.steps {
                expectPanel(step.text)
                if let task = step.task {
                    if let square = task.tap { play(square) }
                    if let move = task.moves?.first { play(move: move) }
                    expectPanel(task.done)
                }
                tap("next")
            }
            expectPanel(guide.finish)
            print("Test Case guide passed: \(guide.id)")
            if guide.id != guides.last?.id { tap("next-guide") }
        }
        XCTAssertFalse(app.buttons["next-guide"].exists)
        tap("main-menu")
        expectPanel("\(guides.count) of \(all.count) finished")
    }
}
