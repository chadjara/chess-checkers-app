/// How strong the computer plays, from true beginner to challenging.
public enum Difficulty: Int, Codable, CaseIterable, Sendable {
    case first = 1, second, third, fourth, fifth
}

/// The habits behind one difficulty level in one game.
///
/// Weaker levels do not pick random moves. They look less far ahead, sometimes
/// forget to look at the reply, and choose loosely among moves that seem close.
public struct PlayingStyle: Sendable {
    var depth: Int
    var nodes = Int.max
    var time: Duration?
    var followsCaptures = true
    /// How far below the best move another may look and still be a likely
    /// choice, in hundredths of a pawn. Zero always plays the best move found.
    var looseness: Double
    /// How often the player looks only at its own move and not at the reply.
    var oversights = 0.0
}

/// Chooses moves for the computer.
public struct ComputerPlayer: Sendable {
    public let level: Difficulty

    public init(level: Difficulty) {
        self.level = level
    }

    /// Thinks off the main thread. Returns nil if the game is over or the
    /// calling task is cancelled.
    public func move<Position: EnginePosition>(in game: Game<Position>) async -> Position.Move? {
        let work = Task.detached(priority: .userInitiated) {
            var random = SystemRandomNumberGenerator()
            return chooseMove(in: game, using: &random)
        }
        return await withTaskCancellationHandler {
            let move = await work.value
            return Task.isCancelled ? nil : move
        } onCancel: {
            work.cancel()
        }
    }

    public func chooseMove<Position: EnginePosition>(
        in game: Game<Position>, using random: inout some RandomNumberGenerator
    ) -> Position.Move? {
        let legal = game.legalMoves
        guard legal.count > 1 else { return legal.first }
        let style = Position.style(for: level)
        let earlier = Array(game.positions.dropLast())
        let search = Search<Position>()
        if style.looseness == 0 {
            let limits = SearchLimits(
                depth: style.depth, nodes: style.nodes, time: style.time, followsCaptures: style.followsCaptures)
            return search.bestMove(in: game.position, after: earlier, limits: limits)?.move
        }

        let overlooksReply = Double.random(in: 0..<1, using: &random) < style.oversights
        let limits = SearchLimits(
            depth: overlooksReply ? 1 : style.depth,
            followsCaptures: overlooksReply ? false : style.followsCaptures)
        let scored = search.scoreMoves(in: game.position, after: earlier, limits: limits)
        guard let best = scored.map(\.score).max() else { return nil }
        // Moves close to the best are likely, and clearly worse ones are not.
        let weights = scored.map { Self.weight(Double(best - $0.score) / style.looseness) }
        var pick = Double.random(in: 0..<weights.reduce(0, +), using: &random)
        for (option, weight) in zip(scored, weights) {
            pick -= weight
            if pick < 0 { return option.move }
        }
        return scored.last?.move
    }

    /// Falls smoothly from 1 toward 0, reaching exactly 0 for moves far worse.
    private static func weight(_ gap: Double) -> Double {
        guard gap < 5 else { return 0 }
        let closeness = 1 - gap / 5
        return closeness * closeness * closeness * closeness
    }
}
