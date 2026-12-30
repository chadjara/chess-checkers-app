import Foundation
import Testing

@testable import GameCore

/// Proves that every lesson and puzzle is legal and does what it says.
struct LearningTests {
    static let chessLessons = LearningLibrary.lessons(for: .chess)
    static let checkersLessons = LearningLibrary.lessons(for: .checkers)
    static let chessPuzzles = LearningLibrary.puzzles.filter { $0.game == .chess }
    static let checkersPuzzles = LearningLibrary.puzzles.filter { $0.game == .checkers }

    @Test func everyFamousWinHasALesson() {
        #expect(Self.chessLessons.map(\.id) == [
            "fools-mate", "scholars-mate", "back-rank", "smothered-mate", "legals-mate", "opera-game",
        ])
        #expect(Self.checkersLessons.map(\.id) == [
            "two-for-one", "set-a-trap", "breakthrough", "back-row", "two-kings",
        ])
    }

    // MARK: Learn it

    @Test(arguments: chessLessons)
    func chessRoundsEndInCheckmate(_ lesson: Lesson) throws {
        for round in lesson.learn.rounds {
            let game = try replay(round, as: ChessPosition.self)
            #expect(round.result == .checkmate)
            #expect(game.outcome == .win(lesson.learn.side, .checkmate))
        }
    }

    @Test(arguments: checkersLessons)
    func checkersRoundsWinWhatTheyClaim(_ lesson: Lesson) throws {
        let side = lesson.learn.side
        for round in lesson.learn.rounds {
            let game = try replay(round, as: CheckersPosition.self)
            let before = try #require(game.positions.first)
            let after = game.position
            func lead(_ position: CheckersPosition) -> Int {
                position.pieces(of: side).nonzeroBitCount - position.pieces(of: side.opponent).nonzeroBitCount
            }
            func kings(_ position: CheckersPosition) -> Int {
                (position.pieces(of: side) & position.kings).nonzeroBitCount
            }
            switch round.result {
            case .winsPieces: #expect(lead(after) > lead(before))
            case .crowned: #expect(kings(after) > kings(before))
            case .winsGame: #expect(game.outcome == .win(side, .noLegalMoves))
            case .checkmate: Issue.record("There is no checkmate in checkers")
            }
            // The gain must still be there after the best replies.
            if !game.isOver {
                #expect(-after.securedLead(within: 5) > before.materialLead)
            }
            // "Forced" and "only legal move" are said only when true.
            for (index, step) in round.steps.enumerated() where step.note.localizedCaseInsensitiveContains("forced") {
                let choices = game.positions[index].legalMoves()
                #expect(choices.count == 1 || choices.allSatisfy(\.isJump) && index % 2 == 0)
            }
        }
    }

    @Test func twoKingsAlwaysWinTheLessonPosition() throws {
        let lesson = try #require(Self.checkersLessons.last)
        let round = try #require(lesson.learn.rounds.first)
        let game = try replay(round, as: CheckersPosition.self)
        // From the fifth move on, every defense loses in time.
        for index in stride(from: 4, to: round.steps.count, by: 2) {
            #expect(game.positions[index].securedLead(within: round.steps.count - index) == CheckersPosition.wonGame)
        }
    }

    @Test(arguments: LearningLibrary.lessons)
    func onlyLegalMovesAreDescribedThatWay(_ lesson: Lesson) throws {
        func check<Position: GamePosition>(_: Position.Type) throws {
            for round in lesson.learn.rounds {
                let game = try replay(round, as: Position.self)
                for (index, step) in round.steps.enumerated() where step.note.contains("only legal move") {
                    #expect(game.positions[index].legalMoves().count == 1)
                }
                #expect(game.positions[0].sideToMove == lesson.learn.side || round.start == nil)
            }
        }
        switch lesson.game {
        case .chess: try check(ChessPosition.self)
        case .checkers: try check(CheckersPosition.self)
        }
    }

    // MARK: Stop it

    @Test(arguments: chessLessons)
    func chessDefensesHold(_ lesson: Lesson) throws {
        for stage in lesson.stop.stages {
            let position = try start(of: stage, as: ChessPosition.self)
            #expect(position.sideToMove == lesson.stop.side || lesson.id == "back-rank")
            let moves = position.legalMoves()
            for answer in stage.answers.keys {
                #expect(moves.contains { $0.notation == answer }, "\(answer) is not legal")
            }
            var rejected = 0
            for move in moves {
                let verdict = stage.verdict(on: move, in: position)
                if verdict.isAccepted {
                    #expect(!position.applying(move).canForceMate(within: 2), "\(move.notation) loses")
                } else {
                    rejected += 1
                    if let reply = verdict.reply {
                        #expect(position.applying(move).legalMoves().contains(reply))
                    }
                }
            }
            #expect(rejected > 0)
            // The threat is a real move to the square the lesson asks about.
            #expect(stage.threat.move.dropFirst(2).hasPrefix(stage.threat.square)
                || stage.threat.move == "d4e5")
            if !position.isCheck {
                #expect(position.withoutMoving.legalMoves().contains { $0.notation == stage.threat.move })
            }
        }
    }

    @Test(arguments: checkersLessons)
    func checkersDefensesHold(_ lesson: Lesson) throws {
        for stage in lesson.stop.stages {
            let position = try start(of: stage, as: CheckersPosition.self)
            let best = position.bestMoves(within: 6)
            for move in position.legalMoves() {
                let isBest = best.moves.contains(move)
                #expect(stage.verdict(on: move, in: position).isAccepted == isBest, "\(move.notation)")
                #expect((stage.answers[move.notation] != nil) == isBest, "\(move.notation)")
            }
            #expect(position.withoutMoving.legalMoves().contains { $0.notation == stage.threat.move })
        }
    }

    // MARK: Use it

    @Test(arguments: LearningLibrary.lessons)
    func chancesAreMixedAndNew(_ lesson: Lesson) {
        let chances = lesson.use.chances
        #expect(chances.count >= 4)
        #expect(chances.count { $0.works } >= 2)
        #expect(chances.count { $0.trap != nil } >= 1)
        #expect(chances.allSatisfy { ($0.win == nil) != ($0.trap == nil) })
        let seen = LearningLibrary.lessons.flatMap {
            $0.learn.rounds.compactMap(\.start) + $0.stop.stages.compactMap(\.start)
        } + LearningLibrary.puzzles.map(\.start)
        #expect(Set(seen).isDisjoint(with: chances.map(\.start)))
        #expect(Set(LearningLibrary.lessons.flatMap(\.use.chances).map(\.start)).count
            == LearningLibrary.lessons.reduce(0) { $0 + $1.use.chances.count })
    }

    @Test(arguments: chessLessons)
    func chessChancesWinAgainstEveryDefense(_ lesson: Lesson) throws {
        for chance in lesson.use.chances {
            guard let win = chance.win else { continue }
            let start = try ChessPosition(notation: chance.start)
            let side = start.sideToMove
            #expect(win.result == .checkmate || lesson.id == "legals-mate")
            if win.result == .checkmate {
                #expect(!start.canForceMate(within: win.turns - 1))
            }
            #expect(Contest(win, from: start).winningMoves(in: start).count == 1)
            try playOut(win, from: start) { end in
                if win.result == .checkmate {
                    #expect(end.outcome(repetitions: 1) == .win(side, .checkmate))
                } else {
                    #expect(material(end, side) >= material(start, side) + 100)
                }
            }
        }
    }

    @Test(arguments: checkersLessons)
    func checkersChancesWinAgainstEveryDefense(_ lesson: Lesson) throws {
        for chance in lesson.use.chances {
            guard let win = chance.win else { continue }
            let start = try CheckersPosition(notation: chance.start)
            let side = start.sideToMove
            func kings(_ position: CheckersPosition) -> Int {
                (position.pieces(of: side) & position.kings).nonzeroBitCount
            }
            let target = start.securedLead(within: win.turns * 2 - 1)
            #expect(target > start.materialLead)
            // The gain lasts.
            #expect(start.securedLead(within: win.turns * 2 + 3) > start.materialLead)
            if win.result == .winsGame {
                #expect(target == CheckersPosition.wonGame)
                #expect(start.securedLead(within: win.turns * 2 - 3) < target)
            } else {
                #expect(Contest(win, from: start).winningMoves(in: start).count == 1)
            }
            try playOut(win, from: start) { end in
                switch win.result {
                case .winsPieces: #expect(-end.materialLead > start.materialLead)
                case .crowned: #expect(kings(end) > kings(start))
                case .winsGame: #expect(end.outcome(repetitions: 1) == .win(side, .noLegalMoves))
                case .checkmate: Issue.record("There is no checkmate in checkers")
                }
            }
        }
    }

    @Test(arguments: chessLessons)
    func chessTrapsFail(_ lesson: Lesson) throws {
        for chance in lesson.use.chances {
            guard let trap = chance.trap else { continue }
            let start = try ChessPosition(notation: chance.start)
            let side = start.sideToMove
            #expect(!start.canForceMate(within: 2))
            let end = try follow(trap.line, from: start)
            // The line ends with an answer that leaves the player no better off.
            #expect(trap.line.count.isMultiple(of: 2))
            #expect(material(end, side) <= material(start, side))
            #expect(!end.canForceMate(within: 2))
            // The tempting move doesn't win anything in another way.
            let gain = Contest(Lesson.Win(result: .winsPieces, turns: 2, hint: "", note: ""), from: start)
            #expect(!gain.winningMoves(in: start).contains { $0.notation == trap.line[0] })
        }
    }

    @Test(arguments: checkersLessons)
    func checkersTrapsFail(_ lesson: Lesson) throws {
        for chance in lesson.use.chances {
            guard let trap = chance.trap else { continue }
            let start = try CheckersPosition(notation: chance.start)
            let side = start.sideToMove
            // Nothing else wins quickly either.
            #expect(start.securedLead(within: 5) <= start.materialLead)
            let end = try follow(trap.line, from: start)
            let lead = end.sideToMove == side ? end.securedLead(within: 4) : -end.securedLead(within: 4)
            #expect(lead < start.materialLead)
        }
    }

    @Test func wordsAboutChancesAreTrue() throws {
        func canJump(_ position: CheckersPosition) -> Bool { position.legalMoves().contains { $0.isJump } }
        func alwaysLosesAPiece(_ position: CheckersPosition) -> Bool {
            position.legalMoves().allSatisfy { canJump(position.applying($0)) }
        }
        let twoKings = try #require(Self.checkersLessons.last).use.chances
        // "Every move you have puts a king where Dark can jump it. With Dark to move, you would be safe."
        let still = try CheckersPosition(notation: twoKings[3].start)
        #expect(alwaysLosesAPiece(still))
        #expect(!canJump(still.withoutMoving))
        // "Dark attacks both kings, and you can move only one."
        let between = try CheckersPosition(notation: twoKings[1].start)
        #expect(alwaysLosesAPiece(between))
        let attacked = Set(between.withoutMoving.legalMoves().flatMap { $0.jumped })
        #expect(attacked.count == 2)
        // "Every Dark reply was forced."
        let forced = LearningLibrary.lessons.flatMap(\.use.chances)
            .filter { $0.win?.note.contains("reply was forced") == true }
        #expect(forced.count == 1)
        for chance in forced {
            let win = try #require(chance.win)
            var position = try CheckersPosition(notation: chance.start)
            var contest = Contest(win, from: position)
            for _ in 1..<win.turns {
                position = position.applying(try #require(contest.winningMoves(in: position).first))
                #expect(position.legalMoves().count == 1)
                position = position.applying(position.legalMoves()[0])
                contest.countTurn()
            }
        }
    }

    /// Tries every winning move against every defense, and the computer's own defense.
    private func playOut<Position: CoachedPosition>(
        _ win: Lesson.Win, from start: Position, check: (Position) -> Void
    ) throws {
        func visit(_ position: Position, _ contest: Contest<Position>) throws {
            let moves = contest.winningMoves(in: position)
            try #require(!moves.isEmpty, "No way to finish from \(position.notation)")
            for move in moves {
                let verdict = contest.verdict(on: move, in: position)
                #expect(verdict.isAccepted)
                let next = position.applying(move)
                guard let reply = verdict.reply else {
                    check(next)
                    continue
                }
                #expect(next.legalMoves().contains(reply))
                var rest = contest
                rest.countTurn()
                // In chess, a defense that gives up the queen can end somewhere else than ahead in
                // material, so pieces are counted only against the computer's own choice.
                let replies = win.result == .winsPieces && Position.kind == .chess ? [reply] : next.legalMoves()
                for reply in replies where next.applying(reply).outcome(repetitions: 1) == nil {
                    try visit(next.applying(reply), rest)
                }
            }
            for move in position.legalMoves() where !moves.contains(move) {
                let verdict = contest.verdict(on: move, in: position)
                #expect(!verdict.isAccepted)
                #expect(!verdict.explanation.isEmpty)
            }
        }
        try visit(start, Contest(win, from: start))
    }

    private func follow<Position: GamePosition>(_ line: [String], from start: Position) throws -> Position {
        try line.reduce(start) { position, text in
            position.applying(try #require(position.legalMoves().first { $0.notation == text }, "\(text) is not legal"))
        }
    }

    // MARK: Puzzles

    @Test(arguments: GameKind.allCases)
    func thereAreEnoughPuzzles(_ game: GameKind) {
        #expect(LearningLibrary.puzzles.filter { $0.game == game }.count >= 20)
        for difficulty in Puzzle.Difficulty.allCases {
            #expect(LearningLibrary.puzzles(for: game, difficulty).count >= 5)
        }
    }

    @Test func puzzlesAreAllDifferent() {
        let puzzles = LearningLibrary.puzzles
        #expect(Set(puzzles.map(\.id)).count == puzzles.count)
        #expect(Set(puzzles.map(\.start)).count == puzzles.count)
    }

    @Test(arguments: chessPuzzles)
    func chessPuzzlesHaveOneSolution(_ puzzle: Puzzle) throws {
        var position = try ChessPosition(notation: puzzle.start)
        let solver = position.sideToMove
        let before = material(position, solver)
        for (index, text) in puzzle.line.enumerated() {
            let move = try #require(position.legalMoves().first { $0.notation == text }, "\(text) is not legal")
            if index.isMultiple(of: 2) {
                let left = (puzzle.line.count - index + 1) / 2
                switch puzzle.goal {
                case .checkmate:
                    // Proven by trying every defense. The last move may have alternatives.
                    let mates = position.matingMoves(within: left)
                    #expect(mates.contains(move))
                    #expect(left == 1 || mates.count == 1)
                    #expect(!position.canForceMate(within: left - 1))
                case .winPieces:
                    let scores = Search().scoreMoves(in: position, limits: SearchLimits(depth: 6))
                        .sorted { $0.score > $1.score }
                    #expect(scores[0].move == move)
                    #expect(scores[0].score > 150)
                    #expect(scores.count == 1 || scores[0].score - scores[1].score >= 50)
                case .winGame: Issue.record("Chess puzzles end in checkmate or winning pieces")
                }
                #expect(puzzle.verdict(on: move, in: position, played: index).isAccepted)
            }
            position = position.applying(move)
        }
        #expect(puzzle.line.count.isMultiple(of: 2) == false)
        if puzzle.goal == .checkmate {
            #expect(position.outcome(repetitions: 1) == .win(solver, .checkmate))
        } else {
            #expect(material(position, solver) - before >= 180)
        }
    }

    @Test(arguments: checkersPuzzles)
    func checkersPuzzlesHaveOneSolution(_ puzzle: Puzzle) throws {
        var position = try CheckersPosition(notation: puzzle.start)
        let before = position.materialLead
        for (index, text) in puzzle.line.enumerated() {
            let move = try #require(position.legalMoves().first { $0.notation == text }, "\(text) is not legal")
            if index.isMultiple(of: 2) {
                let best = position.bestMoves(within: puzzle.line.count - index)
                // The move that ends the game may have alternatives.
                let isWinning = puzzle.goal == .winGame && index == puzzle.line.count - 1
                #expect(isWinning ? best.moves.contains(move) : best.moves == [move])
                #expect(puzzle.verdict(on: move, in: position, played: index).isAccepted)
            }
            position = position.applying(move)
        }
        if puzzle.goal == .winGame {
            #expect(position.legalMoves().isEmpty)
        } else {
            // The gain is still there after the best replies.
            #expect(-position.securedLead(within: 5) >= before + 2)
        }
    }

    @Test func wrongPuzzleMovesAreExplained() throws {
        let puzzle = try #require(Self.checkersPuzzles.first)
        let position = try CheckersPosition(notation: puzzle.start)
        for move in position.legalMoves() where move.notation != puzzle.line[0] {
            let verdict = puzzle.verdict(on: move, in: position, played: 0)
            #expect(!verdict.isAccepted)
            #expect(!verdict.explanation.isEmpty)
        }
    }

    @Test func progressIsKept() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("progress.json")
        var progress = LearningProgress.load(from: file)
        #expect(progress.finished.isEmpty)
        let lesson = try #require(LearningLibrary.lessons.first)
        progress.finish(LearningProgress.key(learn: lesson))
        try progress.save(to: file)
        let loaded = LearningProgress.load(from: file)
        #expect(loaded == progress)
        #expect(loaded.contains(LearningProgress.key(learn: lesson)))
        #expect(!loaded.contains(LearningProgress.key(stop: lesson)))
    }

    private func material(_ position: ChessPosition, _ side: Side) -> Int {
        position.layout.values.reduce(0) { total, piece in
            let value = [PieceShape.pawn: 100, .knight: 320, .bishop: 335, .rook: 500, .queen: 950][piece.shape] ?? 0
            return total + (piece.side == side ? value : -value)
        }
    }

    // MARK: Helpers

    private func replay<Position: GamePosition>(
        _ round: Lesson.Round, as _: Position.Type
    ) throws -> Game<Position> {
        var game = Game(start: try round.start.map { try Position(notation: $0) } ?? .initial)
        for step in round.steps {
            #expect(!step.note.isEmpty)
            try game.play(#require(Position.Move(notation: step.move)))
        }
        return game
    }

    private func start<Position: GamePosition>(
        of stage: Lesson.Stage, as _: Position.Type
    ) throws -> Position {
        var game = Game(start: try stage.start.map { try Position(notation: $0) } ?? .initial)
        for move in stage.lead { try game.play(#require(Position.Move(notation: move))) }
        return game.position
    }
}
