/// An exact search for forced checkmates. It tries every defense, so a yes is
/// a proof. Practical for up to three moves.
extension ChessPosition {
    /// The moves that force checkmate within `count` of the player's own moves.
    public func matingMoves(within count: Int) -> [ChessMove] {
        legalMoves().filter { applying($0).losesToMate(within: count - 1) }
    }

    public func canForceMate(within count: Int) -> Bool {
        guard count > 0 else { return false }
        let next = legalMoves().map { applying($0) }
        // Checks leave the fewest replies, so look at them first.
        if next.contains(where: { $0.isCheck && $0.losesToMate(within: count - 1) }) { return true }
        return count > 1 && next.contains { !$0.isCheck && $0.losesToMate(within: count - 1) }
    }

    /// Whether the player to move is checkmated now, or will be within `count`
    /// more moves by the other side, however they defend.
    func losesToMate(within count: Int) -> Bool {
        let replies = legalMoves()
        if replies.isEmpty { return isCheck }
        guard count > 0 else { return false }
        return replies.allSatisfy { applying($0).canForceMate(within: count) }
    }
}
