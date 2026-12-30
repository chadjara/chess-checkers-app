/// A suggested move and why it is good, in plain English.
public struct Hint<Move: GameMove>: Hashable, Sendable {
    public let move: Move
    public let explanation: String
}

/// What is wrong with a move, and the reply that proves it.
public struct Drawback<Move: GameMove>: Hashable, Sendable {
    public let explanation: String
    public let reply: Move?
}

/// A game the coach can talk about. Every sentence must state something that was
/// checked on the board. When nothing stands out, the lists are empty.
public protocol CoachedPosition: EnginePosition {
    /// Reasons a move is good, most important first. `score` is the engine's
    /// verdict on it for the player to move.
    func reasons(for move: Move, score: Int) -> [String]

    /// The clearest problem with a move, or nil if none stands out.
    func drawback(of move: Move) -> Drawback<Move>?

    /// What `seeking` this result can be worth to the player to move, within
    /// this many of their own turns. The scale is private to each game.
    func prospect(seeking result: Lesson.Result, within turns: Int) -> Int

    /// Whether this move still leads to `target` within this many turns, against any defense.
    func reaches(_ target: Int, seeking result: Lesson.Result, by move: Move, within turns: Int) -> Bool

    /// The defense that holds out longest against a player who has this many
    /// turns left. Returns nil if there is no legal move.
    func toughestReply(to result: Lesson.Result, within turns: Int) -> Move?
}

public enum Coach {
    public static let generalReason = "This was the strongest move I found after looking several moves ahead."

    /// Finds a strong move and explains it, off the main thread. Returns nil if
    /// the game is over or the calling task is cancelled.
    public static func hint<Position: CoachedPosition>(
        for game: Game<Position>, limits: SearchLimits = SearchLimits(nodes: 1_500_000, time: .seconds(1.2))
    ) async -> Hint<Position.Move>? {
        guard !game.isOver else { return nil }
        let work = Task.detached(priority: .userInitiated) { () -> Hint<Position.Move>? in
            let earlier = Array(game.positions.dropLast())
            guard let result = Search<Position>().bestMove(in: game.position, after: earlier, limits: limits) else {
                return nil
            }
            return Hint(
                move: result.move,
                explanation: explanation(of: result.move, in: game.position, score: result.score))
        }
        return await withTaskCancellationHandler {
            let hint = await work.value
            return Task.isCancelled ? nil : hint
        } onCancel: {
            work.cancel()
        }
    }

    /// One or two sentences on why a move is good.
    public static func explanation<Position: CoachedPosition>(
        of move: Position.Move, in position: Position, score: Int
    ) -> String {
        let reasons = position.reasons(for: move, score: score).prefix(2)
        return reasons.isEmpty ? generalReason : reasons.joined(separator: " ")
    }
}

/// Joins names as "the king and the rook" or "the king, the queen, and the rook".
func listed(_ names: [String]) -> String {
    switch names.count {
    case 0: ""
    case 1: names[0]
    case 2: "\(names[0]) and \(names[1])"
    default: names.dropLast().joined(separator: ", ") + ", and \(names[names.count - 1])"
    }
}

/// Small numbers as words.
func spelled(_ number: Int) -> String {
    let words = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
    return words.indices.contains(number) ? words[number] : String(number)
}
