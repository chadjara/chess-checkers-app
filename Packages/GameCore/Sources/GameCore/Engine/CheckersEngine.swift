extension CheckersPosition: EnginePosition {
    public var engineHash: UInt64 {
        let men = UInt64(dark) << 32 | UInt64(light)
        let rest = UInt64(kings) << 1 | (sideToMove == .dark ? 1 : 0)
        return UInt64(0x3C_6E_F3_72).mixed(with: men).mixed(with: rest)
    }

    public var reversibleMoves: Int { quietMoves }
    public var isForced: Bool { canJump }
    public var isDrawnNow: Bool { quietMoves >= Self.quietMoveLimit }
    public func scoreWithoutMoves(ply: Int) -> Int { -EngineScore.win + ply }
    public func isNoisy(_ move: CheckersMove) -> Bool { move.isJump }

    public static func index(of move: CheckersMove) -> Int {
        (move.from.index << 5 | move.to.index) + (move.path.count > 2 ? 1024 : 0)
    }

    public func playing(_ move: CheckersMove) -> CheckersPosition? { applying(move) }

    /// Having to move is often a real disadvantage in checkers, so the engine
    /// never assumes that passing would be worse.
    public var passed: CheckersPosition? { nil }

    /// The same board with the other player to move.
    var withoutMoving: CheckersPosition {
        var next = self
        next.sideToMove = sideToMove.opponent
        return next
    }

    public func engineMoves(noisyOnly: Bool) -> [CheckersMove] {
        guard canJump else { return noisyOnly ? [] : legalMoves() }
        let jumps = legalMoves()
        return jumps.count < 2 ? jumps : jumps.sorted { $0.path.count > $1.path.count }
    }

    public static func style(for level: Difficulty) -> PlayingStyle {
        switch level {
        case .first:
            PlayingStyle(depth: 2, followsCaptures: false, looseness: 14, oversights: 0.45)
        case .second:
            PlayingStyle(depth: 3, followsCaptures: false, looseness: 11, oversights: 0.25)
        case .third:
            PlayingStyle(depth: 4, looseness: 8, oversights: 0.12)
        case .fourth:
            PlayingStyle(depth: 6, looseness: 4, oversights: 0.02)
        case .fifth:
            PlayingStyle(depth: 60, nodes: 3_000_000, time: .seconds(2.5), looseness: 0)
        }
    }

    // MARK: Judging a position

    public var evaluation: Int {
        let darkScore = strength(of: .dark)
        let lightScore = strength(of: .light)
        var score = darkScore - lightScore
        let darkWorth = worth(of: .dark)
        let lightWorth = worth(of: .light)
        let lead = darkWorth - lightWorth
        if lead != 0 {
            // Being ahead matters more with fewer pieces left, so trade when winning.
            score += lead * 12 / (darkWorth + lightWorth) * 10
            score += (lead > 0 ? 1 : -1) * chase(for: lead > 0 ? .dark : .light)
        }
        return (sideToMove == .dark ? score : -score) + 3
    }

    /// Pieces counted in half-checkers, with a king worth one and a half.
    private func worth(of side: Side) -> Int {
        let own = pieces(of: side)
        return own.nonzeroBitCount * 2 + (own & kings).nonzeroBitCount
    }

    private func strength(of side: Side) -> Int {
        let own = pieces(of: side)
        let enemy = pieces(of: side.opponent)
        let men = own & ~kings
        var score = men.nonzeroBitCount * 100 + (own & kings).nonzeroBitCount * 150
        for row in 1..<7 {
            let mask = UInt32(0xF) << UInt32((side == .dark ? row : 7 - row) * 4)
            score += (men & mask).nonzeroBitCount * [0, 1, 3, 5, 8, 14, 26][row]
        }
        // Guards on the back row keep the other side from getting kings.
        if enemy & ~kings != 0 {
            let bridge: UInt32 = side == .dark ? 0b0101 : 0b1010 << 28
            score += (men & CheckersPosition.kingRow(for: side.opponent)).nonzeroBitCount * 5
            if men & bridge == bridge { score += 12 }
        }
        // Squares 14, 15, 18, and 19 control the middle.
        score += (own & 0x0006_6000).nonzeroBitCount * 5
        // Kings are strongest away from the sides.
        score += (own & kings & 0x0666_6660).nonzeroBitCount * 6
        return score
    }

    /// Brings the winner's kings closer to what is left of the other side.
    private func chase(for side: Side) -> Int {
        let enemy = pieces(of: side.opponent)
        guard enemy.nonzeroBitCount <= 3 else { return 0 }
        var bonus = 0
        forEachBit(in: pieces(of: side) & kings) { king in
            let from = CheckersSquare(index: king).point
            var nearest = 8
            forEachBit(in: enemy) { target in
                let to = CheckersSquare(index: target).point
                nearest = min(nearest, max(abs(from.file - to.file), abs(from.rank - to.rank)))
            }
            bonus += (8 - nearest) * 4
        }
        // A lone king is hardest to catch in the double corners.
        let doubleCorners: UInt32 = 0x8800_0011
        bonus -= (enemy & kings & doubleCorners).nonzeroBitCount * 12
        return bonus
    }
}
