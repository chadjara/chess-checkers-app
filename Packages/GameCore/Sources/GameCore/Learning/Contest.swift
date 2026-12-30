/// Plays out a chance against a computer that defends as well as it can.
public struct Contest<Position: CoachedPosition>: Sendable {
    public let win: Lesson.Win
    private let target: Int
    /// The moves the player has left, counting the next one.
    public private(set) var turnsLeft: Int

    public init(_ win: Lesson.Win, from start: Position) {
        self.win = win
        turnsLeft = win.turns
        target = start.prospect(seeking: win.result, within: win.turns)
    }

    public func winningMoves(in position: Position) -> [Position.Move] {
        position.legalMoves().filter { isWinning($0, in: position) }
    }

    private func isWinning(_ move: Position.Move, in position: Position) -> Bool {
        position.reaches(target, seeking: win.result, by: move, within: turnsLeft)
    }

    /// Judges the player's move. After a good one, `reply` is the computer's best
    /// defense, or nil if the play is complete.
    public func verdict(on move: Position.Move, in position: Position) -> Verdict<Position.Move> {
        guard isWinning(move, in: position) else {
            if let drawback = position.drawback(of: move) {
                return Verdict(isAccepted: false, explanation: drawback.explanation, reply: drawback.reply)
            }
            let text = win.result == .checkmate || win.result == .winsGame
                ? "That gives the computer time to get away. Look for a stronger move."
                : "The computer has an answer to that. Look for a stronger move."
            return Verdict(isAccepted: false, explanation: text, reply: nil)
        }
        let next = position.applying(move)
        let isDone = turnsLeft == 1 || next.outcome(repetitions: 1) != nil
        return Verdict(
            isAccepted: true, explanation: isDone ? win.note : "Good. The computer fights back.",
            reply: isDone ? nil : next.toughestReply(to: win.result, within: turnsLeft - 1))
    }

    /// Call after each accepted move.
    public mutating func countTurn() { turnsLeft -= 1 }
}

extension ChessPosition {
    public func prospect(seeking result: Lesson.Result, within turns: Int) -> Int {
        // Coming out ahead means winning at least a pawn.
        result == .checkmate ? 0 : materialLead + 100
    }

    public func reaches(
        _ target: Int, seeking result: Lesson.Result, by move: ChessMove, within turns: Int
    ) -> Bool {
        let next = applying(move)
        if result == .checkmate { return next.losesToMate(within: turns - 1) }
        // Look four moves ahead, which is enough to see the checkmate behind an offered queen.
        return -next.securedLead(within: 4, atLeast: -target, atMost: -target + 1) >= target
    }

    public func toughestReply(to result: Lesson.Result, within turns: Int) -> ChessMove? {
        guard result == .checkmate else { return Search().bestMove(in: self, limits: SearchLimits(depth: 4))?.move }
        func survival(_ move: ChessMove) -> Int {
            let next = applying(move)
            return (1...max(turns, 1)).first { next.canForceMate(within: $0) } ?? turns + 1
        }
        let moves = legalMoves().map { (move: $0, survival: survival($0)) }
        let longest = moves.map(\.survival).max()
        return moves.first { $0.survival == longest }?.move
    }

    /// The material lead the player to move can keep after this many moves by both
    /// sides together, following captures to the end.
    private func securedLead(within turns: Int, atLeast low: Int, atMost high: Int) -> Int {
        var low = low
        var best = -Self.checkmated
        if turns <= 0 {
            if isCheck, legalMoves().isEmpty { return best }
            // Nobody has to capture.
            best = materialLead
            low = max(low, best)
            if low >= high { return best }
        }
        var hasMove = false
        for move in engineMoves(noisyOnly: turns <= 0) {
            guard let next = playing(move) else { continue }
            hasMove = true
            best = max(best, -next.securedLead(within: turns - 1, atLeast: -high, atMost: -low))
            low = max(low, best)
            if low >= high { return best }
        }
        return hasMove || turns <= 0 ? best : isCheck ? -Self.checkmated : 0
    }

    private static let checkmated = 100_000

    /// How far ahead the player to move is, in hundredths of a pawn.
    private var materialLead: Int {
        layout.values.reduce(0) { total, piece in
            let worth = [PieceShape.pawn: 100, .knight: 320, .bishop: 335, .rook: 500, .queen: 950][piece.shape] ?? 0
            return total + (piece.side == sideToMove ? worth : -worth)
        }
    }
}

extension CheckersPosition {
    public func prospect(seeking result: Lesson.Result, within turns: Int) -> Int {
        securedLead(within: turns * 2 - 1)
    }

    public func reaches(
        _ target: Int, seeking result: Lesson.Result, by move: CheckersMove, within turns: Int
    ) -> Bool {
        -applying(move).securedLead(within: turns * 2 - 2) >= target
    }

    public func toughestReply(to result: Lesson.Result, within turns: Int) -> CheckersMove? {
        let replies = bestMoves(within: turns * 2).moves
        // Among equal defenses, put off losing the game for as long as possible.
        func survival(_ move: CheckersMove) -> Int {
            let next = applying(move)
            return (1...max(turns, 1)).first { next.securedLead(within: $0 * 2 - 1) >= Self.wonGame } ?? turns + 1
        }
        let options = replies.map { (move: $0, survival: survival($0)) }
        let longest = options.map(\.survival).max()
        return options.first { $0.survival == longest }?.move
    }
}
