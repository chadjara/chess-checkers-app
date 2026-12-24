extension CheckersPosition: CoachedPosition {
    public func reasons(for move: CheckersMove, score: Int) -> [String] {
        let next = applying(move)
        let opponent = sideToMove.opponent == .dark ? "Dark" : "Light"
        let taken = move.captured.count
        var reasons: [String] = []

        if next.legalMoves().isEmpty {
            return ["This wins the game, because \(opponent) has no moves left."]
        }
        if score > EngineScore.certainty {
            reasons.append("This leads to a win, whatever \(opponent) does.")
        }
        let choices = legalMoves()
        if choices.count == 1 {
            reasons.append(
                move.isJump ? "This jump is your only legal move, and jumps must be taken."
                    : "This is your only legal move.")
        }

        let isCrowned = self[move.from]?.isKing == false && next[move.to]?.isKing == true
        let returned = next.longestJump
        if taken > 0, choices.count > 1 {
            let pieces = taken == 1 ? "a piece" : "\(spelled(taken)) pieces"
            reasons.append(
                returned == 0 ? "This takes \(pieces), and nothing can be jumped back." : "This takes \(pieces).")
        }
        if isCrowned {
            reasons.append("This crowns your piece, so it can now move backward too.")
        }
        if taken == 0 {
            if let trade = next.forcedTrade {
                reasons.append(
                    "This gives up \(trade.given == 1 ? "a piece" : "\(spelled(trade.given)) pieces"), but the jump "
                        + "is forced and lets you take \(spelled(trade.taken)) back.")
            }
            let threat = withoutMoving.longestJump
            if threat > 0, returned == 0 {
                reasons.append(
                    threat == 1 ? "This keeps your piece from being jumped."
                        : "This keeps your pieces from being jumped.")
            }
            if returned == 0, !canJump, next.withoutMoving.longestJump > 0 {
                reasons.append("This threatens to jump next turn.")
            }
        }

        if reasons.isEmpty, returned == 0, let piece = next[move.to], !piece.isKing {
            let rowsLeft = sideToMove == .dark ? 7 - move.to.point.rank : move.to.point.rank
            if rowsLeft == 1 {
                reasons.append("This piece is now one step from becoming a king.")
            } else if [14, 15, 18, 19].contains(move.to.number) {
                reasons.append("This takes a square in the center, and nothing can jump it there.")
            } else {
                reasons.append("This is a safe move that gives nothing to jump.")
            }
        }
        return reasons
    }

    public func drawback(of move: CheckersMove) -> Drawback<CheckersMove>? {
        let next = applying(move)
        let opponent = sideToMove.opponent == .dark ? "Dark" : "Light"
        let replies = next.legalMoves()
        guard let reply = replies.max(by: { $0.captured.count < $1.captured.count }) else { return nil }
        let lost = reply.captured.count
        if lost > 0, next.applying(reply).longestJump <= lost - move.captured.count || lost > 1 {
            let pieces = lost == 1 ? "a piece" : "\(spelled(lost)) pieces"
            return Drawback(explanation: "That lets \(opponent) jump \(pieces) with \(reply.notation).", reply: reply)
        }
        if let crowning = replies.first(where: {
            next[$0.from]?.isKing == false && next.applying($0)[$0.to]?.isKing == true
        }) {
            return Drawback(explanation: "That lets \(opponent) get a king with \(crowning.notation).", reply: crowning)
        }
        return nil
    }

    // MARK: Facts about the board

    /// The most pieces the player to move can take in one turn.
    var longestJump: Int {
        canJump ? legalMoves().map(\.captured.count).max() ?? 0 : 0
    }

    /// If the player to move must jump, and every way of doing so lets the other
    /// side take more in return, how much is given and taken at the least.
    var forcedTrade: (given: Int, taken: Int)? {
        guard canJump else { return nil }
        var worst: (given: Int, taken: Int)?
        for jump in legalMoves() {
            let given = jump.captured.count
            let taken = applying(jump).longestJump
            guard taken > given else { return nil }
            if worst == nil || taken - given < worst!.taken - worst!.given { worst = (given, taken) }
        }
        return worst
    }
}
