/// One famous win: how to play it, how to stop it, and when it works.
public struct Lesson: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let game: GameKind
    public let title: String
    public let summary: String
    public let learn: Attack
    public let stop: Defense
    public let use: Trial

    /// The winning side: play it with an explanation of each move, then alone.
    public struct Attack: Codable, Hashable, Sendable {
        public let side: Side
        public let intro: String
        public let rounds: [Round]
        public let finish: String
    }

    /// One position played through to its result.
    public struct Round: Codable, Hashable, Sendable {
        /// Nil for the usual starting position.
        public let start: String?
        public let steps: [Step]
        public let result: Result
    }

    public struct Step: Codable, Hashable, Sendable {
        public let move: String
        public let note: String
    }

    /// What a round ends with. Tests prove each of these.
    public enum Result: String, Codable, Sendable {
        case checkmate, winsPieces, crowned, winsGame
    }

    /// The defending side: spot the threat, then stop it.
    public struct Defense: Codable, Hashable, Sendable {
        public let side: Side
        public let intro: String
        public let stages: [Stage]
        public let finish: String
    }

    public struct Stage: Codable, Hashable, Sendable {
        public let start: String?
        /// Moves that lead from the start to the position in question.
        public let lead: [String]
        public let threat: Threat
        /// What to do once the threat is found.
        public let task: String
        /// Moves that stop the threat, each with a reason.
        public let answers: [String: String]
        /// What to say about a move that is neither listed nor clearly bad.
        public let otherwise: Otherwise
    }

    public struct Threat: Codable, Hashable, Sendable {
        public let question: String
        /// The square to tap.
        public let square: String
        /// The move that would carry out the threat if nothing were done.
        public let move: String
        public let note: String
    }

    public struct Otherwise: Codable, Hashable, Sendable {
        public let isAccepted: Bool
        public let note: String
    }

    /// New positions, some where the play works and some where it only looks that
    /// way. The player always moves first.
    public struct Trial: Codable, Hashable, Sendable {
        public let intro: String
        public let chances: [Chance]
        public let finish: String
    }

    /// Holds either a win or a trap.
    public struct Chance: Codable, Hashable, Sendable {
        public let start: String
        public let question: String
        public let win: Win?
        public let trap: Trap?

        /// Whether the play works here.
        public var works: Bool { win != nil }
    }

    /// The play works, however the other side defends.
    public struct Win: Codable, Hashable, Sendable {
        public let result: Result
        /// How many moves of their own the player needs.
        public let turns: Int
        /// Said to a player who missed the chance.
        public let hint: String
        /// Said when it is done.
        public let note: String
    }

    /// The play fails.
    public struct Trap: Codable, Hashable, Sendable {
        /// The tempting move, the reply that spoils it, and what follows.
        public let line: [String]
        public let note: String
    }
}

/// The response to a move tried in a lesson or puzzle.
public struct Verdict<Move: GameMove>: Hashable, Sendable {
    public let isAccepted: Bool
    public let explanation: String
    /// The other side's move that shows the problem, if there is one.
    public let reply: Move?

    public init(isAccepted: Bool, explanation: String, reply: Move?) {
        self.isAccepted = isAccepted
        self.explanation = explanation
        self.reply = reply
    }
}

extension Lesson.Stage {
    public func verdict<Position: CoachedPosition>(
        on move: Position.Move, in position: Position
    ) -> Verdict<Position.Move> {
        if let reason = answers[move.notation] {
            return Verdict(isAccepted: true, explanation: reason, reply: nil)
        }
        if let drawback = position.drawback(of: move) {
            return Verdict(isAccepted: false, explanation: drawback.explanation, reply: drawback.reply)
        }
        return Verdict(isAccepted: otherwise.isAccepted, explanation: otherwise.note, reply: nil)
    }
}
