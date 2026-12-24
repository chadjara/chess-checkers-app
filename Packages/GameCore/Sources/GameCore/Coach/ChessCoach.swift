extension ChessPosition: CoachedPosition {
    public func reasons(for move: ChessMove, score: Int) -> [String] {
        guard let piece = self[move.from] else { return [] }
        let next = applying(move)
        let side = sideToMove
        var reasons: [String] = []

        if next.isCheck, !next.hasLegalMove { return ["This is checkmate."] }
        if legalMoves().count == 1 {
            return [isCheck ? "This is the only way out of check." : "This is your only legal move."]
        }
        if score > EngineScore.certainty, let plies = EngineScore.pliesToEnd(score) {
            let moves = (plies + 1) / 2
            reasons.append("This forces checkmate in \(spelled(moves)) moves, whatever the reply.")
        }
        // Passing is not possible in check, so threats are compared only otherwise.
        let threatsBefore = isCheck ? [] : withoutMoving.winnablePieces()
        if !isCheck, withoutMoving.hasMateInOne, !next.hasMateInOne {
            reasons.append("This stops a checkmate that was threatened.")
        }

        if let sentence = captureReason(move, piece: piece, next: next) { reasons.append(sentence) }
        if let promotion = move.promotion {
            reasons.append("This turns your pawn into a \(promotion.name).")
        }
        if isCheck { reasons.append("This gets your king out of check.") }

        let isSafe = next.captureGain(on: move.to) == 0
        let targets = isSafe ? next.targets(of: move.to, by: side) : []
        let newTargets = targets.filter { target in
            next.isCheck && next[target]?.kind == .king || captureGain(on: target) <= 0
        }
        if !newTargets.isEmpty, newTargets.count == targets.count || targets.count >= 2 {
            let names = targets.sorted { next.rankOfTarget($0) > next.rankOfTarget($1) }
                .compactMap { next[$0].map { "the \($0.kind.name)" } }
            if targets.count >= 2 {
                reasons.append("This attacks \(listed(names)) at the same time.")
            } else if next.isCheck {
                reasons.append("This gives check, so it must be answered right away.")
            } else {
                reasons.append("This attacks \(names[0]).")
            }
        } else if next.isCheck, isSafe {
            reasons.append("This gives check, so it must be answered right away.")
        }
        if !next.isCheck, isSafe, next.withoutMoving.hasMateInOne, !hasMateInOne {
            reasons.append("This threatens checkmate next move.")
        }

        if !threatsBefore.isEmpty {
            let threatsAfter = Set(next.winnablePieces())
            if threatsBefore.contains(move.from), !threatsAfter.contains(move.to), self[move.to] == nil {
                reasons.append("This moves your \(piece.kind.name) out of danger.")
            } else if let saved = threatsBefore
                .filter({ $0 != move.from && !threatsAfter.contains($0) && next[$0]?.side == side })
                .max(by: { (self[$0]?.kind.value ?? 0) < (self[$1]?.kind.value ?? 0) }),
                let kind = self[saved]?.kind {
                let guards = next.attacks(from: move.to) & saved.bit != 0
                reasons.append(
                    guards ? "This protects your \(kind.name)." : "This stops the threat to your \(kind.name).")
            }
        }

        if reasons.isEmpty { reasons = quietReasons(move, piece: piece, next: next) }
        return reasons
    }

    private func captureReason(_ move: ChessMove, piece: ChessPiece, next: ChessPosition) -> String? {
        let isPassing = piece.kind == .pawn && move.to == enPassantSquare
        guard let taken = isPassing ? .pawn : self[move.to]?.kind else { return nil }
        if !next.canCapture(on: move.to) {
            return "This takes the \(taken.name), and nothing can take back."
        }
        if taken.value >= piece.kind.value + 100 {
            return "This takes the \(taken.name), which is worth more than your \(piece.kind.name)."
        }
        if taken == piece.kind || abs(taken.value - piece.kind.value) < 50 {
            return "This offers an even trade: your \(piece.kind.name) for the \(taken.name)."
        }
        if next.captureGain(on: move.to) == 0 {
            return "This takes the \(taken.name), and taking back would lose material."
        }
        return nil
    }

    /// Useful things about a calm move, each of them true by definition or
    /// counted on the board.
    private func quietReasons(_ move: ChessMove, piece: ChessPiece, next: ChessPosition) -> [String] {
        let homeRank = sideToMove == .white ? 0 : 7
        let isOpening = fullmoveNumber <= 12
        switch piece.kind {
        case .king where abs(move.to.file - move.from.file) == 2:
            return ["Castling moves your king away from the center and brings a rook into play."]
        case .knight, .bishop:
            let before = attacks(from: move.from).nonzeroBitCount
            let after = next.attacks(from: move.to).nonzeroBitCount
            if isOpening, move.from.rank == homeRank, after > before {
                return ["This brings your \(piece.kind.name) into the game, where it reaches more squares."]
            }
        case .pawn:
            if next.isPassedPawn(move.to) {
                return ["This advances a passed pawn, which no enemy pawn can stop."]
            }
            let isCentral = move.to.file == 3 || move.to.file == 4
            if isOpening, isCentral, move.to.rank == 3 || move.to.rank == 4 {
                return ["This pawn claims space in the center of the board."]
            }
        case .rook:
            if pawns & (0x0101_0101_0101_0101 << UInt64(move.to.file)) == 0, move.to.file != move.from.file {
                return ["This puts your rook on an open file, with no pawns in its way."]
            }
        default:
            break
        }
        return []
    }

    public func drawback(of move: ChessMove) -> Drawback<ChessMove>? {
        let next = applying(move)
        guard next.hasLegalMove else {
            return next.isCheck ? nil : Drawback(explanation: "That is stalemate, so the game ends in a draw.", reply: nil)
        }
        if let mate = next.mateInOne {
            return Drawback(
                explanation: "That allows \(next.plainPhrase(for: mate)), which is checkmate.", reply: mate)
        }
        if let result = Search<ChessPosition>().bestMove(
            in: next, limits: SearchLimits(depth: 5, nodes: 250_000)),
           result.score > EngineScore.certainty, let plies = EngineScore.pliesToEnd(result.score) {
            let name = next.plainPhrase(for: result.move)
            return Drawback(
                explanation: "That allows \(name), which forces checkmate in \(spelled((plies + 1) / 2)) moves.",
                reply: result.move)
        }
        let lost = next.winnablePieces().max { next.captureGain(on: $0) < next.captureGain(on: $1) }
        if let lost, next.captureGain(on: lost) >= 100, let kind = next[lost]?.kind,
           let reply = next.legalMoves().filter({ $0.to == lost })
               .min(by: { (next[$0.from]?.kind.value ?? 0) < (next[$1.from]?.kind.value ?? 0) }) {
            // Losing a piece matters only if this move did not take as much first.
            let taken = self[move.to]?.kind.value ?? 0
            if next.captureGain(on: lost) > taken {
                return Drawback(
                    explanation: "That lets the \(next[reply.from]?.kind.name ?? "other side") take your \(kind.name).",
                    reply: reply)
            }
        }
        return nil
    }

    // MARK: Facts about the board

    /// The squares a piece attacks from where it stands.
    func attacks(from square: ChessSquare) -> UInt64 {
        guard let piece = self[square] else { return 0 }
        switch piece.kind {
        case .pawn: return ChessAttacks.pawn(piece.side, square.index)
        case .knight: return ChessAttacks.knight[square.index]
        case .bishop: return ChessAttacks.bishop(square.index, occupied: occupied)
        case .rook: return ChessAttacks.rook(square.index, occupied: occupied)
        case .queen:
            return ChessAttacks.bishop(square.index, occupied: occupied)
                | ChessAttacks.rook(square.index, occupied: occupied)
        case .king: return ChessAttacks.king[square.index]
        }
    }

    func canCapture(on square: ChessSquare) -> Bool {
        candidateMoves(noisyOnly: true).contains { $0.to == square && playing($0) != nil }
    }

    /// What the player to move wins by capturing on a square, if both sides
    /// keep taking with their least valuable piece and may stop at any time.
    func captureGain(on square: ChessSquare) -> Int {
        guard let target = self[square], target.side != sideToMove, target.kind != .king else { return 0 }
        let captures = candidateMoves(noisyOnly: true)
            .filter { $0.to == square && $0.promotion == nil || $0.to == square && $0.promotion == .queen }
            .sorted { (self[$0.from]?.kind.value ?? 0) < (self[$1.from]?.kind.value ?? 0) }
        for move in captures {
            // The king counts as the most expensive capturer.
            if self[move.from]?.kind == .king, captures.count > 1, move != captures.last { continue }
            guard let next = playing(move) else { continue }
            let promotion = move.promotion.map { $0.value - 100 } ?? 0
            return max(0, target.kind.value + promotion - next.captureGain(on: square))
        }
        return 0
    }

    /// The other side's pieces that the player to move can win material by taking.
    func winnablePieces() -> [ChessSquare] {
        var squares: [ChessSquare] = []
        forEachBit(in: pieces(of: sideToMove.opponent) & ~kings) { index in
            let square = ChessSquare(index: index)
            if captureGain(on: square) > 0 { squares.append(square) }
        }
        return squares
    }

    var mateInOne: ChessMove? {
        legalMoves().first { move in
            let next = applying(move)
            return next.isCheck && !next.hasLegalMove
        }
    }

    var hasMateInOne: Bool { mateInOne != nil }

    /// Enemy pieces that the piece on `square` could capture next with a gain,
    /// plus the king if it is in check from there.
    private func targets(of square: ChessSquare, by side: Side) -> [ChessSquare] {
        guard let attacker = self[square] else { return [] }
        var squares: [ChessSquare] = []
        forEachBit(in: attacks(from: square) & pieces(of: side.opponent)) { index in
            let target = ChessSquare(index: index)
            guard let piece = self[target] else { return }
            let isGuarded = isAttacked(target, by: side.opponent)
            if piece.kind == .king || !isGuarded && piece.kind != .pawn
                || piece.kind.value >= attacker.kind.value + 100 && attacker.kind != .king {
                squares.append(target)
            }
        }
        return squares
    }

    private func rankOfTarget(_ square: ChessSquare) -> Int {
        guard let kind = self[square]?.kind else { return 0 }
        return kind == .king ? 10_000 : kind.value
    }

    func isPassedPawn(_ square: ChessSquare) -> Bool {
        guard let piece = self[square], piece.kind == .pawn else { return false }
        var isPassed = true
        forEachBit(in: pawns & pieces(of: piece.side.opponent)) { index in
            let other = ChessSquare(index: index)
            let isAhead = piece.side == .white ? other.rank > square.rank : other.rank < square.rank
            if isAhead, abs(other.file - square.file) <= 1 { isPassed = false }
        }
        return isPassed
    }
}

extension ChessPieceKind {
    var name: String {
        switch self {
        case .pawn: "pawn"
        case .knight: "knight"
        case .bishop: "bishop"
        case .rook: "rook"
        case .queen: "queen"
        case .king: "king"
        }
    }
}
