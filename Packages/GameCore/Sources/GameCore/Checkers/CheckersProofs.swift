/// Exact searches that try every reply, used to prove what puzzles and lessons
/// claim. Practical for positions a few moves deep.
extension CheckersPosition {
    /// A won game, on the same scale as `materialLead`.
    public static let wonGame = 1000

    /// How far ahead the player to move is, with a man worth 2 and a king 3.
    public var materialLead: Int {
        worth(of: sideToMove) - worth(of: sideToMove.opponent)
    }

    /// The lead the player to move can be sure of after this many turns by both
    /// sides together, plus any jumps still pending at the end.
    public func securedLead(within turns: Int) -> Int {
        securedLead(within: turns, atLeast: -Self.wonGame - 1, atMost: Self.wonGame + 1)
    }

    private func securedLead(within turns: Int, atLeast low: Int, atMost high: Int) -> Int {
        let mustJump = canJump
        if turns <= 0, !mustJump { return legalMoves().isEmpty ? -Self.wonGame : materialLead }
        var low = low
        var best = -Self.wonGame
        for move in legalMoves() {
            let lead = -applying(move).securedLead(within: turns - 1, atLeast: -high, atMost: -low)
            best = max(best, lead)
            low = max(low, best)
            if low >= high { break }
        }
        return best
    }

    /// The moves that secure the largest lead, and that lead.
    public func bestMoves(within turns: Int) -> (moves: [CheckersMove], lead: Int) {
        let leads = legalMoves().map { ($0, -applying($0).securedLead(within: turns - 1)) }
        let best = leads.map(\.1).max() ?? -Self.wonGame
        return (leads.filter { $0.1 == best }.map(\.0), best)
    }
}
