import Testing

@testable import GameCore

/// Proves that every step of every guide is legal and does what it says.
struct GuideTests {
    static let chess = LearningLibrary.guides(for: .chess)
    static let checkers = LearningLibrary.guides(for: .checkers)

    @Test(arguments: GameKind.allCases)
    func everyGameHasRulesForksAndEndgames(_ game: GameKind) {
        let guides = LearningLibrary.guides(for: game)
        #expect(guides.first?.topic == .rules)
        #expect(Set(guides.map(\.topic)) == Set(Guide.Topic.allCases))
        #expect(Set(guides.map(\.id)).count == guides.count)
    }

    @Test(arguments: chess)
    func chessStepsDoWhatTheySay(_ guide: Guide) throws {
        try check(guide, as: ChessPosition.self) { goal, position in try Self.moves(for: goal, in: position) }
    }

    @Test(arguments: checkers)
    func checkersStepsDoWhatTheySay(_ guide: Guide) throws {
        try check(guide, as: CheckersPosition.self) { goal, position in try Self.moves(for: goal, in: position) }
    }

    /// Plays every step, comparing the moves it accepts with all those that reach its goal.
    private func check<Position: CoachedPosition>(
        _ guide: Guide, as _: Position.Type, moves: (Guide.Goal, Position) throws -> [Position.Move]
    ) throws {
        let squares = Set((0..<64).compactMap { Position.name(of: BoardPoint(file: $0 % 8, rank: $0 / 8)) })
        var position: Position?
        for step in guide.steps {
            if let start = step.start { position = try Position(notation: start) }
            let now = try #require(position, "The first step needs a position")
            #expect(squares.isSuperset(of: step.marks ?? []))
            #expect(!step.title.isEmpty && !step.text.isEmpty)

            let outcome = now.outcome(repetitions: 1)
            switch step.shows {
            case .checkmate: #expect(outcome == .win(now.sideToMove.opponent, .checkmate))
            case .stalemate: #expect(outcome == .draw(.stalemate))
            case .draw: #expect(outcome == .draw(.insufficientMaterial))
            case nil: #expect(outcome == nil)
            }

            guard let task = step.task else { continue }
            #expect(!task.hint.isEmpty && !task.done.isEmpty)
            #expect((task.tap == nil) != (task.moves == nil), "A task is either a tap or a move")
            if let tap = task.tap { #expect(squares.contains(tap)) }
            guard let accepted = task.moves else { continue }
            #expect(now.sideToMove == .first)
            let legal = now.legalMoves()
            #expect(Set(legal.map(\.notation)).isSuperset(of: accepted), "\(step.title)")
            #expect(!accepted.isEmpty)
            if let goal = task.goal {
                let proven = try moves(goal, now).map(\.notation)
                #expect(Set(proven) == Set(accepted), "\(guide.id), \(step.title): \(goal)")
            }
            for move in legal {
                let verdict = task.verdict(on: move, in: now)
                #expect(verdict.isAccepted == accepted.contains(move.notation))
                #expect(!verdict.explanation.isEmpty)
            }
            // The board carries on from here only when there was one way to do it.
            position = nil
            if accepted.count == 1, let move = legal.first(where: { $0.notation == accepted[0] }) {
                var next = now.applying(move)
                if let reply = task.reply {
                    next = next.applying(try #require(next.legalMoves().first { $0.notation == reply }))
                }
                position = next
            } else {
                #expect(task.reply == nil)
            }
        }
    }

    // MARK: Chess goals

    private static func moves(for goal: Guide.Goal, in position: ChessPosition) throws -> [ChessMove] {
        let king = try #require(position.layout.first { $0.value == BoardPiece(shape: .king, side: .white) }?.key)
        return position.legalMoves().filter { move in
            let next = position.applying(move)
            switch goal {
            case .check: return next.isCheck
            case .checkmate: return next.outcome(repetitions: 1) == .win(.white, .checkmate)
            case .castle: return move.from.point == king && abs(move.to.file - move.from.file) == 2
            case .enPassant: return move.to == position.enPassantSquare && position[move.from]?.kind == .pawn
            case .promotion: return move.promotion == .queen && !next.canCapture(on: move.to)
            case .forcedPromotion: return canForcePromotion(from: next, within: 7)
            case .stepAway: return position.isCheck && move.from.point == king
            case .block: return position.isCheck && move.from.point != king && position[move.to] == nil
            case .captureChecker: return position.isCheck && position[move.to] != nil
            case .bestCapture:
                let gain = position.captureGain(on: move.to)
                return gain > 0 && gain == position.legalMoves().map { position.captureGain(on: $0.to) }.max()
            case .fork: return isFork(move, in: position)
            case .stopFork:
                return !next.legalMoves().contains { isFork($0, in: next) } && next.winnablePieces().isEmpty
            default:
                Issue.record("\(goal) is not a chess goal")
                return false
            }
        }
    }

    /// Whether a move attacks two pieces at once and wins at least a minor
    /// piece's worth, less a pawn, against every reply.
    private static func isFork(_ move: ChessMove, in position: ChessPosition) -> Bool {
        let next = position.applying(move)
        let targets = next.layout.filter { point, piece in
            piece.side == next.sideToMove && piece.shape != .pawn
                && next.attacks(from: move.to) & ChessSquare(file: point.file, rank: point.rank)!.bit != 0
        }
        guard targets.count >= 2, next.hasLegalMove, next.captureGain(on: move.to) < 200 else { return false }
        return next.legalMoves().allSatisfy { reply in
            let after = next.applying(reply)
            return after.legalMoves().contains { after.captureGain(on: $0.to) >= 200 }
        }
    }

    /// Whether White, who has just moved, gets a safe queen against every defense.
    private static func canForcePromotion(from position: ChessPosition, within turns: Int) -> Bool {
        var known: [ChessPosition: Bool] = [:]
        func white(_ position: ChessPosition, _ turns: Int) -> Bool {
            guard turns > 0, position.pawns != 0 else { return false }
            return position.legalMoves().contains { move in
                let next = position.applying(move)
                if move.promotion == .queen, !next.canCapture(on: move.to), next.hasLegalMove { return true }
                return move.promotion == nil && black(next, turns - 1)
            }
        }
        func black(_ position: ChessPosition, _ turns: Int) -> Bool {
            var key = position.repetitionKey
            key.fullmoveNumber = turns + 1
            if let known = known[key] { return known }
            let replies = position.legalMoves()
            let result = !replies.isEmpty && replies.allSatisfy { white(position.applying($0), turns) }
            known[key] = result
            return result
        }
        return black(position, turns)
    }

    // MARK: Checkers goals

    private static func moves(for goal: Guide.Goal, in position: CheckersPosition) throws -> [CheckersMove] {
        let legal = position.legalMoves()
        return legal.filter { move in
            let next = position.applying(move)
            switch goal {
            case .longestJump:
                return move.isJump && move.captured.count == legal.map(\.captured.count).max()
            case .crown: return next.kings.nonzeroBitCount > position.kings.nonzeroBitCount
            case .win: return next.outcome(repetitions: 1) == .win(.dark, .noLegalMoves)
            case .forcedWin:
                // The quickest win against every defense.
                let turns = (1...5).first { position.securedLead(within: $0) == CheckersPosition.wonGame }
                return turns.map { -next.securedLead(within: $0 - 1) == CheckersPosition.wonGame } ?? false
            case .bestJump: return move.isJump && position.bestMoves(within: 4).moves.contains(move)
            case .doubleThreat:
                let threatened = Set(next.withoutMoving.legalMoves().flatMap(\.captured))
                return !next.canJump && threatened.count >= 2 && next.legalMoves().allSatisfy { reply in
                    let after = next.applying(reply)
                    return after.canJump && after.securedLead(within: 4) > position.materialLead
                }
            case .safe: return position.drawback(of: move) == nil
            default:
                Issue.record("\(goal) is not a checkers goal")
                return false
            }
        }
    }

    // MARK: Claims in the text

    @Test func queenOnF7WouldBeStalemate() throws {
        for (start, move) in [("7k/8/6K1/8/8/5Q2/8/8 w - - 0 1", "f3f7"), ("7k/Q7/5K2/8/8/8/8/8 w - - 0 1", "a7f7")] {
            let position = try ChessPosition(notation: start)
            let next = position.applying(try #require(ChessMove(notation: move)))
            #expect(next.outcome(repetitions: 1) == .draw(.stalemate))
        }
    }

    /// "A king is close" and "running won't work" hold on these boards.
    @Test func thePawnRaceDependsOnOneStep() throws {
        let lateByOne = try ChessPosition(notation: "8/8/1P6/8/5k2/8/8/K7 b - - 0 1")
        #expect(Self.canForcePromotion(from: lateByOne, within: 4))
        let blocked = try ChessPosition(notation: "4k3/8/4K3/4P3/8/8/8/8 w - - 0 1")
        #expect(!blocked.legalMoves().contains { $0.from.description == "e5" })
    }

    @Test func onlyOneReplyWhereTheTextSaysSo() throws {
        let position = try ChessPosition(notation: "4k3/4P3/3K4/8/8/8/8/8 b - - 0 1")
        #expect(position.legalMoves().map(\.notation) == ["e8f7"])
    }

    /// The last step on kings: the new king has another jump but may not take it.
    @Test func becomingAKingEndsTheTurn() throws {
        let position = try CheckersPosition(notation: "B:W26,27:B22")
        let next = position.applying(try #require(position.legalMoves().first))
        #expect(next.sideToMove == .light)
        #expect(next.withoutMoving.canJump)
    }
}
