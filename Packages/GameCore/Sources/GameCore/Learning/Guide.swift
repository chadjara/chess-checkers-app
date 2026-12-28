/// A short lesson on the rules or on a basic idea, taken one small step at a time.
public struct Guide: Codable, Hashable, Identifiable, Sendable {
    public enum Topic: String, Codable, CaseIterable, Sendable {
        case rules, forks, endgames
    }

    public let id: String
    public let game: GameKind
    public let topic: Topic
    public let title: String
    public let summary: String
    public let steps: [Step]
    public let finish: String

    /// Something to read, and usually something to do. The learner always plays
    /// the side that moves first.
    public struct Step: Codable, Hashable, Sendable {
        public let title: String
        public let text: String
        /// Nil to carry on from the step before.
        public let start: String?
        /// Squares to point out.
        public let marks: [String]?
        /// What the position shows, when the text says so.
        public let shows: Sight?
        /// Nil when there is only something to read.
        public let task: Task?
    }

    public enum Sight: String, Codable, Sendable {
        case checkmate, stalemate, draw
    }

    /// Either a square to tap or a move to play.
    public struct Task: Codable, Hashable, Sendable {
        public let tap: String?
        /// Every move that counts.
        public let moves: [String]?
        /// What those moves, and no others, achieve.
        public let goal: Goal?
        /// Said after anything else.
        public let hint: String
        /// Said when it is done.
        public let done: String
        /// The other side's answer.
        public let reply: String?
    }

    /// What the moves of a task achieve. Tests prove each of these.
    public enum Goal: String, Codable, Sendable {
        // Chess
        case check, checkmate, castle, enPassant, promotion, forcedPromotion
        case stepAway, block, captureChecker
        case bestCapture, fork, stopFork
        // Checkers
        case longestJump, crown, win, forcedWin, doubleThreat, bestJump
        /// Any other move gives something away.
        case safe
    }
}

extension Guide.Task {
    public func verdict<Position: CoachedPosition>(
        on move: Position.Move, in position: Position
    ) -> Verdict<Position.Move> {
        if moves?.contains(move.notation) == true {
            return Verdict(isAccepted: true, explanation: done, reply: nil)
        }
        // Where the point is safety, show what the move would cost.
        if goal == .safe, let drawback = position.drawback(of: move) {
            return Verdict(isAccepted: false, explanation: drawback.explanation, reply: drawback.reply)
        }
        return Verdict(isAccepted: false, explanation: hint, reply: nil)
    }
}
