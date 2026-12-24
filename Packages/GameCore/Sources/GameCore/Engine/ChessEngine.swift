extension ChessPosition: EnginePosition {
    public var engineHash: UInt64 {
        var hash: UInt64 = sideToMove == .white ? 0x51_7C_C1_B7 : 0x27_22_0A_95
        hash = hash.mixed(with: white).mixed(with: black).mixed(with: pawns).mixed(with: knights)
        hash = hash.mixed(with: bishops).mixed(with: rooks).mixed(with: queens).mixed(with: kings)
        var extra = UInt64(castlingRights.rawValue)
        if let target = enPassantSquare,
           ChessAttacks.pawn(sideToMove.opponent, target.index) & pawns & pieces(of: sideToMove) != 0 {
            extra |= UInt64(target.index + 1) << 8
        }
        return hash.mixed(with: extra)
    }

    public var reversibleMoves: Int { halfmoveClock }
    public var isForced: Bool { isCheck }
    public var isDrawnNow: Bool { halfmoveClock >= 100 || hasInsufficientMaterial }

    public func scoreWithoutMoves(ply: Int) -> Int {
        isCheck ? -EngineScore.win + ply : 0
    }

    public func isNoisy(_ move: ChessMove) -> Bool {
        move.promotion != nil || occupied & move.to.bit != 0
            || (move.to == enPassantSquare && pawns & move.from.bit != 0)
    }

    public static func index(of move: ChessMove) -> Int {
        move.from.index << 6 | move.to.index
    }

    public func playing(_ move: ChessMove) -> ChessPosition? {
        let next = applying(move)
        return next.isInCheck(sideToMove) ? nil : next
    }

    public var passed: ChessPosition? {
        // With only pawns left, having to move can itself be a disadvantage.
        guard (knights | bishops | rooks | queens) & pieces(of: sideToMove) != 0 else { return nil }
        return withoutMoving
    }

    /// The same board with the other player to move.
    var withoutMoving: ChessPosition {
        var next = self
        next.sideToMove = sideToMove.opponent
        next.enPassantSquare = nil
        next.halfmoveClock += 1
        return next
    }

    public func engineMoves(noisyOnly: Bool) -> [ChessMove] {
        let moves = candidateMoves(noisyOnly: noisyOnly)
        // Take the most valuable piece with the least valuable one first.
        var noisy: [(value: Int, move: ChessMove)] = []
        var quiet: [ChessMove] = []
        for move in moves {
            if isNoisy(move) {
                let gain = (self[move.to]?.kind.value ?? 100) + (move.promotion?.value ?? 0)
                noisy.append((gain * 16 - (self[move.from]?.kind.value ?? 0), move))
            } else {
                quiet.append(move)
            }
        }
        noisy.sort { $0.value > $1.value }
        return noisy.map(\.move) + quiet
    }

    public static func style(for level: Difficulty) -> PlayingStyle {
        switch level {
        case .first:
            // Sees only its own move, so it grabs pieces and overlooks replies.
            PlayingStyle(depth: 1, followsCaptures: false, looseness: 55)
        case .second:
            // Sees one reply, but sometimes forgets to look.
            PlayingStyle(depth: 2, followsCaptures: false, looseness: 45, oversights: 0.45)
        case .third:
            PlayingStyle(depth: 2, looseness: 30, oversights: 0.22)
        case .fourth:
            PlayingStyle(depth: 3, looseness: 12, oversights: 0.04)
        case .fifth:
            PlayingStyle(depth: 60, nodes: 3_000_000, time: .seconds(2.5), looseness: 0)
        }
    }
}

extension ChessPieceKind {
    /// Usual worth in hundredths of a pawn.
    var value: Int {
        switch self {
        case .pawn: 100
        case .knight: 320
        case .bishop: 335
        case .rook: 500
        case .queen: 950
        case .king: 0
        }
    }
}

// MARK: Judging a position

/// Square values built from simple rules of thumb: knights and kings-in-endings
/// belong in the center, pawns should advance, and the king hides early on.
private enum ChessTables {
    static func table(_ value: (_ file: Int, _ rank: Int) -> Int) -> [Int] {
        (0..<64).map { value($0 & 7, $0 >> 3) }
    }

    /// 0 in the middle four squares, rising to 3 at the edge.
    static func edge(_ x: Int) -> Int { x < 4 ? 3 - x : x - 4 }

    /// How far a square is from the middle four, counted along both directions.
    static func distance(_ file: Int, _ rank: Int) -> Int { edge(file) + edge(rank) }

    static let pawnEarly = table { file, rank in
        let isCentral = file == 3 || file == 4
        let central: [Int] = isCentral ? [0, -14, 6, 26, 34, 40, 50, 0] : [0, 2, 3, 5, 12, 28, 50, 0]
        return central[rank] - (edge(file) == 1 && rank == 2 ? 2 : 0)
    }
    static let pawnLate = table { _, rank in [0, 0, 6, 16, 34, 62, 100, 0][rank] }
    static let knight = table { file, rank in
        let bonuses: [Int] = [-8, 0, 0, 0, 8, 8, 0, 0]
        let rankBonus: Int = bonuses[rank]
        return 26 - 11 * distance(file, rank) + rankBonus
    }
    static let bishop = table { file, rank in
        let homePenalty = rank == 0 ? 10 : 0
        return 14 - 5 * distance(file, rank) - homePenalty
    }
    static let rook = table { file, rank in
        switch rank {
        case 6: 22
        case 0: 3 - 2 * edge(file)
        default: 0
        }
    }
    static let queen = table { file, rank in 6 - 3 * distance(file, rank) }
    static let kingEarly = table { file, rank in
        let shelters: [Int] = [22, 34, 8, -6, -6, 0, 38, 24]
        switch rank {
        case 0: return shelters[file]
        case 1: return shelters[file] - 30
        default: return -30 - 18 * rank
        }
    }
    static let kingLate = table { file, rank in 30 - 12 * distance(file, rank) }

    static let files: [UInt64] = (0..<8).map { 0x0101_0101_0101_0101 << UInt64($0) }
    static let nearbyFiles: [UInt64] = (0..<8).map { file in
        let left: UInt64 = file > 0 ? files[file - 1] : 0
        let right: UInt64 = file < 7 ? files[file + 1] : 0
        return left | right
    }
    /// All ranks above a given one.
    static let above: [UInt64] = (0..<8).map { $0 == 7 ? 0 : ~0 << UInt64(($0 + 1) * 8) }
    /// All ranks below a given one.
    static let below: [UInt64] = (0..<8).map { (1 << UInt64($0 * 8)) - 1 }
}

extension ChessPosition {
    public var evaluation: Int {
        let (whiteEarly, whiteLate) = strength(of: .white)
        let (blackEarly, blackLate) = strength(of: .black)
        // 24 with every piece on the board, 0 with only kings and pawns.
        let minors = (knights | bishops).nonzeroBitCount
        let majors = rooks.nonzeroBitCount * 2 + queens.nonzeroBitCount * 4
        let phase = min(24, minors + majors)
        let late = whiteLate - blackLate + endingBonus(lead: whiteLate - blackLate, phase: phase)
        let score = ((whiteEarly - blackEarly) * phase + late * (24 - phase)) / 24
        return (sideToMove == .white ? score : -score) + 10
    }

    private func strength(of side: Side) -> (early: Int, late: Int) {
        let own = pieces(of: side)
        let enemyPawns = pawns & pieces(of: side.opponent)
        let ownPawns = pawns & own
        let flip = side == .white ? 0 : 56
        let all = occupied
        var early = 0
        var late = 0

        forEachBit(in: ownPawns) { square in
            let view = square ^ flip
            let file = square & 7
            early += 100 + ChessTables.pawnEarly[view]
            late += 110 + ChessTables.pawnLate[view]
            let rank = square >> 3
            let ahead = side == .white ? ChessTables.above[rank] : ChessTables.below[rank]
            if enemyPawns & ahead & (ChessTables.files[file] | ChessTables.nearbyFiles[file]) == 0 {
                let progress = view >> 3
                early += progress * progress * 2
                late += progress * progress * 4
            }
            if ownPawns & ChessTables.nearbyFiles[file] == 0 {
                early -= 12
                late -= 12
            }
            if ownPawns & ahead & ChessTables.files[file] != 0 {
                early -= 10
                late -= 18
            }
        }
        var unmovedMinors = 0
        let homeRow: UInt64 = side == .white ? 0xFF : 0xFF << 56
        forEachBit(in: knights & own) { square in
            let value = 320 + ChessTables.knight[square ^ flip]
                + 3 * ((ChessAttacks.knight[square] & ~own).nonzeroBitCount - 4)
            early += value
            late += value
            if homeRow & (1 << UInt64(square)) != 0 { unmovedMinors += 1 }
        }
        let ownBishops = bishops & own
        forEachBit(in: ownBishops) { square in
            let value = 335 + ChessTables.bishop[square ^ flip]
                + 4 * ((ChessAttacks.bishop(square, occupied: all) & ~own).nonzeroBitCount - 6)
            early += value
            late += value
            if homeRow & (1 << UInt64(square)) != 0 { unmovedMinors += 1 }
        }
        if ownBishops.nonzeroBitCount >= 2 {
            early += 28
            late += 40
        }
        forEachBit(in: rooks & own) { square in
            let file = ChessTables.files[square & 7]
            let open = pawns & file == 0 ? 22 : ownPawns & file == 0 ? 11 : 0
            early += 500 + ChessTables.rook[square ^ flip] + open
            late += 520 + ChessTables.rook[square ^ flip]
                + 3 * ((ChessAttacks.rook(square, occupied: all) & ~own).nonzeroBitCount - 7)
        }
        forEachBit(in: queens & own) { square in
            // An early queen outing while the minor pieces sleep invites trouble.
            let isHome = square ^ flip == 3
            early += 950 + ChessTables.queen[square ^ flip] - (isHome ? 0 : unmovedMinors * 7)
            late += 960 + ChessTables.queen[square ^ flip] * 2
        }
        let king = (kings & own).trailingZeroBitCount
        if king < 64 {
            early += ChessTables.kingEarly[king ^ flip]
            late += ChessTables.kingLate[king ^ flip]
            if (king ^ flip) >> 3 == 0 {
                early += 9 * (ChessAttacks.king[king] & ownPawns).nonzeroBitCount
            }
        }
        return (early, late)
    }

    /// In a won ending, drives the losing king to the edge with the winning
    /// king close by, which is how checkmates happen.
    private func endingBonus(lead: Int, phase: Int) -> Int {
        guard abs(lead) > 350, phase <= 12 else { return 0 }
        let winner = lead > 0 ? white : black
        let strong = (kings & winner).trailingZeroBitCount
        let weak = (kings & ~winner).trailingZeroBitCount
        guard strong < 64, weak < 64 else { return 0 }
        let pushed = ChessTables.edge(weak & 7) + ChessTables.edge(weak >> 3)
        let distance = abs((strong & 7) - (weak & 7)) + abs((strong >> 3) - (weak >> 3))
        let bonus = pushed * 14 + (14 - distance) * 6
        return lead > 0 ? bonus : -bonus
    }
}
