import XCTest

/// Plays every lesson in the training ground from both sides, reading the moves
/// from the app's own file.
final class LessonTests: AppTestCase {
    private struct Lesson: Decodable {
        struct Learn: Decodable {
            var side: String
            var rounds: [Round]
            var finish: String
        }
        struct Round: Decodable {
            var start: String?
            var steps: [Step]
        }
        struct Step: Decodable {
            var move: String
            var note: String
        }
        struct Stop: Decodable {
            var stages: [Stage]
            var finish: String
        }
        struct Stage: Decodable {
            struct Threat: Decodable {
                var question: String
                var square: String
                var note: String
            }
            var threat: Threat
            var answers: [String: String]
        }
        var id: String
        var game: String
        var learn: Learn
        var stop: Stop
    }

    // The longest chess lesson has as many moves as the others together. The
    // tests are divided so that a slow machine can finish each one in time.
    func testLongestChessLesson() throws { try playLessons { $0.game == "chess" && isLongest($0) } }
    func testOtherChessLessons() throws { try playLessons { $0.game == "chess" && !isLongest($0) } }
    func testEveryCheckersLesson() throws { try playLessons { $0.game == "checkers" } }

    private func isLongest(_ lesson: Lesson) -> Bool {
        lesson.learn.rounds.reduce(0) { $0 + $1.steps.count } > 20
    }

    private func playLessons(where isIncluded: (Lesson) -> Bool) throws {
        let lessons = try resource("lessons", as: [Lesson].self).filter(isIncluded)
        XCTAssertFalse(lessons.isEmpty)
        try launch()
        tap("open-training")
        for lesson in lessons {
            let button = app.buttons["learn-\(lesson.id)"]
            for _ in 0..<8 where !(button.exists && button.isHittable) { app.swipeUp() }
            tap("learn-\(lesson.id)")
            learn(lesson)
            tap("open-stop")
            stop(lesson)
            print("Test Case lesson passed: \(lesson.id)")
            app.navigationBars.buttons.firstMatch.tap()
        }
    }

    private func learn(_ lesson: Lesson) {
        for round in lesson.learn.rounds {
            for (index, step) in round.steps.enumerated() where isPlayers(index, in: round, of: lesson) {
                // The note appears once the other side has answered.
                expectPanel(step.note)
                play(move: step.move)
            }
            expectPanel(round.steps[round.steps.count - 1].note)
            tap("next")
        }
        expectPanel("Now from memory")
        for round in lesson.learn.rounds {
            for (index, step) in round.steps.enumerated() {
                if isPlayers(index, in: round, of: lesson) {
                    play(move: step.move)
                } else {
                    expect(squares(of: step.move).0, "empty")
                    // The board unlocks a moment after the piece arrives.
                    Thread.sleep(forTimeInterval: 1)
                }
            }
            // The next round needs a moment to appear.
            Thread.sleep(forTimeInterval: 1)
        }
        expectPanel(lesson.learn.finish)
    }

    private func stop(_ lesson: Lesson) {
        for stage in lesson.stop.stages {
            expectPanel(stage.threat.question)
            play(stage.threat.square)
            expectPanel(stage.threat.note)
            let answer = stage.answers.min { $0.key < $1.key }!
            play(move: answer.key)
            expectPanel(answer.value)
            tap("next")
        }
        expectPanel(lesson.stop.finish)
    }

    private func isPlayers(_ index: Int, in round: Lesson.Round, of lesson: Lesson) -> Bool {
        // Chess writes "w" or "b" after the board. Checkers starts with "B" for Dark or "W" for Light.
        let firstMoves: Bool = switch round.start {
        case nil: true
        case let start?: lesson.game == "chess" ? start.split(separator: " ")[1] == "w" : start.hasPrefix("B")
        }
        return (index.isMultiple(of: 2) == firstMoves) == (lesson.learn.side == "first")
    }
}
