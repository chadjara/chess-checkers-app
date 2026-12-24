/// An American checkers position with the full rules of movement.
public struct CheckersPosition: GamePosition {
    public static let kind = GameKind.checkers
    public static let initial = CheckersPosition(dark: 0x0000_0FFF, light: 0xFFF0_0000)

    /// 40 moves by each side.
    static let quietMoveLimit = 80

    public internal(set) var sideToMove: Side
    /// Single moves since the last capture or advance by a regular piece.
    public internal(set) var quietMoves: Int

    /// Bit n stands for square n + 1.
    var dark: UInt32
    var light: UInt32
    var kings: UInt32

    init(dark: UInt32, light: UInt32, kings: UInt32 = 0, sideToMove: Side = .dark, quietMoves: Int = 0) {
        self.dark = dark
        self.light = light
        self.kings = kings
        self.sideToMove = sideToMove
        self.quietMoves = quietMoves
    }

    // MARK: Reading the board

    func pieces(of side: Side) -> UInt32 {
        side == .dark ? dark : light
    }

    public subscript(square: CheckersSquare) -> CheckersPiece? {
        let bit = square.bit
        guard (dark | light) & bit != 0 else { return nil }
        return CheckersPiece(side: dark & bit != 0 ? .dark : .light, isKing: kings & bit != 0)
    }

    public var layout: [BoardPoint: BoardPiece] {
        var layout: [BoardPoint: BoardPiece] = [:]
        forEachBit(in: dark | light) { index in
            let square = CheckersSquare(index: index)
            guard let piece = self[square] else { return }
            layout[square.point] = BoardPiece(
                shape: piece.isKing ? .crownedChecker : .checker, side: piece.side
            )
        }
        return layout
    }

    public static func name(of point: BoardPoint) -> String? {
        CheckersSquare(point)?.description
    }

    public func text(for move: CheckersMove) -> String { move.notation }

    static func kingRow(for side: Side) -> UInt32 {
        side == .dark ? 0xF000_0000 : 0x0000_000F
    }

    // MARK: Results

    public func outcome(repetitions: Int) -> GameOutcome? {
        if !hasLegalMove { return .win(sideToMove.opponent, .noLegalMoves) }
        if repetitions >= 3 { return .draw(.repetition) }
        if quietMoves >= Self.quietMoveLimit { return .draw(.fortyMoveRule) }
        return nil
    }

    public var repetitionKey: CheckersPosition {
        var key = self
        key.quietMoves = 0
        return key
    }

    // MARK: Moves

    /// Every legal move. When any jump exists, only jumps are legal.
    public func legalMoves() -> [CheckersMove] {
        canJump ? jumpMoves() : plainMoves()
    }

    private var hasLegalMove: Bool { !legalMoves().isEmpty }

    /// `neighbors[square][direction]`, with -1 off the board. Directions 0 and 1
    /// go toward square 32, and 2 and 3 toward square 1.
    private static let neighbors = neighborTable(distance: 1)
    private static let landings = neighborTable(distance: 2)

    private static func neighborTable(distance: Int) -> [[Int]] {
        (0..<32).map { index in
            let point = CheckersSquare(index: index).point
            return [(-1, 1), (1, 1), (-1, -1), (1, -1)].map { step in
                CheckersSquare(BoardPoint(
                    file: point.file + step.0 * distance,
                    rank: point.rank + step.1 * distance
                ))?.index ?? -1
            }
        }
    }

    private func directions(isKing: Bool) -> Range<Int> {
        if isKing { return 0..<4 }
        return sideToMove == .dark ? 0..<2 : 2..<4
    }

    private func plainMoves() -> [CheckersMove] {
        let occupied = dark | light
        var moves: [CheckersMove] = []
        forEachBit(in: pieces(of: sideToMove)) { from in
            for direction in directions(isKing: kings & (1 << UInt32(from)) != 0) {
                let to = Self.neighbors[from][direction]
                guard to >= 0, occupied & (1 << UInt32(to)) == 0 else { continue }
                moves.append(CheckersMove(path: [CheckersSquare(index: from), CheckersSquare(index: to)]))
            }
        }
        return moves
    }

    /// Whether the player to move has any jump, without listing them.
    var canJump: Bool {
        let enemies = pieces(of: sideToMove.opponent)
        let empty = ~(dark | light)
        var remaining = pieces(of: sideToMove)
        while remaining != 0 {
            let from = remaining.trailingZeroBitCount
            remaining &= remaining - 1
            for direction in directions(isKing: kings & (1 << UInt32(from)) != 0) {
                let to = Self.landings[from][direction]
                if to >= 0, empty & (1 << UInt32(to)) != 0,
                   enemies & (1 << UInt32(Self.neighbors[from][direction])) != 0 {
                    return true
                }
            }
        }
        return false
    }

    private func jumpMoves() -> [CheckersMove] {
        var moves: [CheckersMove] = []
        forEachBit(in: pieces(of: sideToMove)) { from in
            let bit = UInt32(1) << UInt32(from)
            // The moving piece has left its start square, so it may land there again.
            extendJump(
                path: [from],
                enemies: pieces(of: sideToMove.opponent),
                empty: ~(dark | light) | bit,
                isKing: kings & bit != 0,
                into: &moves
            )
        }
        return moves
    }

    /// Follows every jump from the end of `path`, recording only finished ones.
    /// `enemies` holds the pieces not yet jumped, since none may be jumped twice.
    private func extendJump(
        path: [Int], enemies: UInt32, empty: UInt32, isKing: Bool, into moves: inout [CheckersMove]
    ) {
        let from = path[path.count - 1]
        var canContinue = false
        // A regular piece that reaches the king row is crowned and stops there.
        // It has no forward moves left from that row, so the loop finds none.
        for direction in directions(isKing: isKing) {
            let to = Self.landings[from][direction]
            guard to >= 0, empty & (1 << UInt32(to)) != 0 else { continue }
            let over = UInt32(1) << UInt32(Self.neighbors[from][direction])
            guard enemies & over != 0 else { continue }
            canContinue = true
            extendJump(
                path: path + [to], enemies: enemies & ~over, empty: empty, isKing: isKing, into: &moves
            )
        }
        if !canContinue, path.count > 1 {
            moves.append(CheckersMove(path: path.map { CheckersSquare(index: $0) }))
        }
    }

    public func applying(_ move: CheckersMove) -> CheckersPosition {
        let from = move.from.bit
        let to = move.to.bit
        let side = sideToMove
        precondition(pieces(of: side) & from != 0, "No piece to move on \(move.from)")
        let wasKing = kings & from != 0
        let taken = move.captured.reduce(UInt32(0)) { $0 | $1.bit }

        var next = self
        let keep = ~(from | taken)
        next.dark &= keep
        next.light &= keep
        next.kings &= keep
        if side == .dark { next.dark |= to } else { next.light |= to }
        if wasKing || to & Self.kingRow(for: side) != 0 { next.kings |= to }
        next.quietMoves = wasKing && taken == 0 ? quietMoves + 1 : 0
        next.sideToMove = side.opponent
        return next
    }
}
