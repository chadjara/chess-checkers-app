/// A position with one best way to play, found in the app's own computer games.
public struct Puzzle: Codable, Hashable, Identifiable, Sendable {
    public enum Difficulty: Int, Codable, CaseIterable, Sendable {
        case easy = 1, medium, hard
    }

    public enum Goal: String, Codable, Sendable {
        case checkmate, winPieces, winGame
    }

    public let id: String
    public let game: GameKind
    public let difficulty: Difficulty
    public let goal: Goal
    public let start: String
    /// The solver's moves and the replies, starting and ending with the solver.
    public let line: [String]

    /// How many moves the solver plays.
    public var length: Int { (line.count + 1) / 2 }
}

extension Puzzle {
    /// Judges the solver's move after `played` moves of the line.
    public func verdict<Position: CoachedPosition>(
        on move: Position.Move, in position: Position, played: Int
    ) -> Verdict<Position.Move> {
        let isLast = played == line.count - 1
        // Any move that wins on the spot finishes a puzzle about winning.
        let endsGame: Bool = if case .win? = position.applying(move).outcome(repetitions: 1) {
            goal != .winPieces
        } else {
            false
        }
        if move.notation == line[played] || endsGame {
            let explanation = isLast || endsGame
                ? position.reasons(for: move, score: 0).first ?? "That finishes it."
                : "That's the move. Keep going."
            return Verdict(isAccepted: true, explanation: explanation, reply: nil)
        }
        if let drawback = position.drawback(of: move) {
            return Verdict(isAccepted: false, explanation: drawback.explanation, reply: drawback.reply)
        }
        let left = (line.count - played + 1) / 2
        let explanation = switch goal {
        case .checkmate: "That doesn't force checkmate in \(spelled(left)). Look for something stronger."
        case .winPieces, .winGame: "There is a stronger move here. Try again."
        }
        return Verdict(isAccepted: false, explanation: explanation, reply: nil)
    }
}
