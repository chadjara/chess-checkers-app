extension ChessPosition {
    public func legalMoves() -> [ChessMove] {
        candidateMoves().filter(isSafe)
    }

    var hasLegalMove: Bool {
        candidateMoves().contains(where: isSafe)
    }

    /// Whether a move leaves the mover's own king out of check.
    private func isSafe(_ move: ChessMove) -> Bool {
        !applying(move).isInCheck(sideToMove)
    }

    /// Moves that follow each piece's movement but may expose its own king.
    /// `noisyOnly` limits them to captures and promotions, for the engine.
    func candidateMoves(noisyOnly: Bool = false) -> [ChessMove] {
        var moves: [ChessMove] = []
        moves.reserveCapacity(48)
        let own = pieces(of: sideToMove)
        let all = occupied
        let allowed = noisyOnly ? pieces(of: sideToMove.opponent) : ~own

        func add(_ from: Int, _ targets: UInt64) {
            forEachBit(in: targets & allowed) { to in
                moves.append(ChessMove(from: ChessSquare(index: from), to: ChessSquare(index: to)))
            }
        }

        addPawnMoves(to: &moves, noisyOnly: noisyOnly)
        forEachBit(in: knights & own) { add($0, ChessAttacks.knight[$0]) }
        forEachBit(in: (bishops | queens) & own) { add($0, ChessAttacks.bishop($0, occupied: all)) }
        forEachBit(in: (rooks | queens) & own) { add($0, ChessAttacks.rook($0, occupied: all)) }
        forEachBit(in: kings & own) { add($0, ChessAttacks.king[$0]) }
        if !noisyOnly { addCastling(to: &moves) }
        return moves
    }

    private func addPawnMoves(to moves: inout [ChessMove], noisyOnly: Bool) {
        let side = sideToMove
        let forward = side == .white ? 8 : -8
        let startRank = side == .white ? 1 : 6
        let lastRank = side == .white ? 7 : 0
        let all = occupied
        let capturable = pieces(of: side.opponent) | (enPassantSquare?.bit ?? 0)

        forEachBit(in: pawns & pieces(of: side)) { from in
            var targets = ChessAttacks.pawn(side, from) & capturable
            let one = from + forward
            if all & (1 << UInt64(one)) == 0, !noisyOnly || one >> 3 == lastRank {
                targets |= 1 << UInt64(one)
                let two = one + forward
                if from >> 3 == startRank, all & (1 << UInt64(two)) == 0 {
                    targets |= 1 << UInt64(two)
                }
            }
            forEachBit(in: targets) { to in
                let start = ChessSquare(index: from)
                let end = ChessSquare(index: to)
                if end.rank == lastRank {
                    for kind in ChessPieceKind.promotionChoices {
                        moves.append(ChessMove(from: start, to: end, promotion: kind))
                    }
                } else {
                    moves.append(ChessMove(from: start, to: end))
                }
            }
        }
    }

    /// Castling: king and rook unmoved, nothing between them, and the king
    /// neither in check nor passing through an attacked square. The landing
    /// square is checked with every other move, in `isSafe`.
    private func addCastling(to moves: inout [ChessMove]) {
        let isWhite = sideToMove == .white
        let home = isWhite ? 0 : 56
        let kingside = castlingRights.contains(isWhite ? .whiteKingside : .blackKingside)
        let queenside = castlingRights.contains(isWhite ? .whiteQueenside : .blackQueenside)
        guard kingside || queenside, !isCheck else { return }

        let row = (occupied >> UInt64(home)) & 0xFF
        let king = ChessSquare(index: home + 4)
        let enemy = sideToMove.opponent
        if kingside, row & 0b0110_0000 == 0, !isAttacked(home + 5, by: enemy) {
            moves.append(ChessMove(from: king, to: ChessSquare(index: home + 6)))
        }
        if queenside, row & 0b0000_1110 == 0, !isAttacked(home + 3, by: enemy) {
            moves.append(ChessMove(from: king, to: ChessSquare(index: home + 2)))
        }
    }
}
