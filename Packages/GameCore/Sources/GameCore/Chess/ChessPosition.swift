/// A chess position with the full rules of movement.
public struct ChessPosition: GamePosition {
    public static let kind = GameKind.chess
    public static let initial: ChessPosition = {
        var position = ChessPosition()
        let backRank: [ChessPieceKind] = [
            .rook, .knight, .bishop, .queen, .king, .bishop, .knight, .rook,
        ]
        for (file, kind) in backRank.enumerated() {
            position.place(ChessPiece(kind: kind, side: .white), at: 1 << UInt64(file))
            position.place(ChessPiece(kind: .pawn, side: .white), at: 1 << UInt64(8 + file))
            position.place(ChessPiece(kind: .pawn, side: .black), at: 1 << UInt64(48 + file))
            position.place(ChessPiece(kind: kind, side: .black), at: 1 << UInt64(56 + file))
        }
        position.castlingRights = .all
        return position
    }()

    public internal(set) var sideToMove = Side.white
    public internal(set) var castlingRights: CastlingRights = []
    /// The square a pawn has just skipped, whether or not it can be captured there.
    public internal(set) var enPassantSquare: ChessSquare?
    /// Single moves since the last capture or pawn move.
    public internal(set) var halfmoveClock = 0
    public internal(set) var fullmoveNumber = 1

    var white: UInt64 = 0
    var black: UInt64 = 0
    var pawns: UInt64 = 0
    var knights: UInt64 = 0
    var bishops: UInt64 = 0
    var rooks: UInt64 = 0
    var queens: UInt64 = 0
    var kings: UInt64 = 0

    /// An empty board, for building positions.
    init() {}

    // MARK: Reading the board

    var occupied: UInt64 { white | black }

    func pieces(of side: Side) -> UInt64 {
        side == .white ? white : black
    }

    public subscript(square: ChessSquare) -> ChessPiece? {
        let bit = square.bit
        guard occupied & bit != 0, let kind = kind(at: bit) else { return nil }
        return ChessPiece(kind: kind, side: white & bit != 0 ? .white : .black)
    }

    private func kind(at bit: UInt64) -> ChessPieceKind? {
        if pawns & bit != 0 { return .pawn }
        if knights & bit != 0 { return .knight }
        if bishops & bit != 0 { return .bishop }
        if rooks & bit != 0 { return .rook }
        if queens & bit != 0 { return .queen }
        if kings & bit != 0 { return .king }
        return nil
    }

    public var layout: [BoardPoint: BoardPiece] {
        var layout: [BoardPoint: BoardPiece] = [:]
        forEachBit(in: occupied) { index in
            let square = ChessSquare(index: index)
            guard let piece = self[square] else { return }
            layout[square.point] = BoardPiece(shape: piece.kind.shape, side: piece.side)
        }
        return layout
    }

    /// Whether `side` attacks `square`, by any piece, pinned or not.
    public func isAttacked(_ square: ChessSquare, by side: Side) -> Bool {
        isAttacked(square.index, by: side)
    }

    func isAttacked(_ square: Int, by side: Side) -> Bool {
        let attackers = pieces(of: side)
        if ChessAttacks.knight[square] & knights & attackers != 0 { return true }
        if ChessAttacks.king[square] & kings & attackers != 0 { return true }
        // A pawn attacks this square exactly when an enemy pawn here would attack it.
        if ChessAttacks.pawn(side.opponent, square) & pawns & attackers != 0 { return true }
        let diagonal = (bishops | queens) & attackers
        if diagonal != 0, ChessAttacks.bishop(square, occupied: occupied) & diagonal != 0 { return true }
        let straight = (rooks | queens) & attackers
        return straight != 0 && ChessAttacks.rook(square, occupied: occupied) & straight != 0
    }

    public func isInCheck(_ side: Side) -> Bool {
        let king = kings & pieces(of: side)
        return king != 0 && isAttacked(king.trailingZeroBitCount, by: side.opponent)
    }

    public var isCheck: Bool { isInCheck(sideToMove) }

    public var checkedKing: BoardPoint? {
        guard isCheck else { return nil }
        return ChessSquare(index: (kings & pieces(of: sideToMove)).trailingZeroBitCount).point
    }

    public static func name(of point: BoardPoint) -> String? {
        ChessSquare(file: point.file, rank: point.rank)?.description
    }

    // MARK: Results

    public func outcome(repetitions: Int) -> GameOutcome? {
        // Checkmate comes first: it wins even on the move that completes a draw count.
        if !hasLegalMove {
            return isCheck ? .win(sideToMove.opponent, .checkmate) : .draw(.stalemate)
        }
        if hasInsufficientMaterial { return .draw(.insufficientMaterial) }
        if repetitions >= 3 { return .draw(.repetition) }
        if halfmoveClock >= 100 { return .draw(.fiftyMoveRule) }
        return nil
    }

    /// True when no sequence of moves could give checkmate: bare kings, one
    /// bishop or knight, or only bishops that all stand on the same color.
    var hasInsufficientMaterial: Bool {
        if pawns | rooks | queens != 0 { return false }
        let minors = knights | bishops
        if minors.nonzeroBitCount <= 1 { return true }
        let darkSquares: UInt64 = 0xAA55_AA55_AA55_AA55
        return knights == 0 && (bishops & darkSquares == 0 || bishops & ~darkSquares == 0)
    }

    /// Repetition ignores the clocks, and counts an en passant square only when
    /// a pawn could legally capture there.
    public var repetitionKey: ChessPosition {
        var key = self
        key.halfmoveClock = 0
        key.fullmoveNumber = 1
        if let target = enPassantSquare,
           !legalMoves().contains(where: { $0.to == target && pawns & $0.from.bit != 0 }) {
            key.enPassantSquare = nil
        }
        return key
    }

    // MARK: Changing the board

    mutating func place(_ piece: ChessPiece, at bit: UInt64) {
        if piece.side == .white { white |= bit } else { black |= bit }
        switch piece.kind {
        case .pawn: pawns |= bit
        case .knight: knights |= bit
        case .bishop: bishops |= bit
        case .rook: rooks |= bit
        case .queen: queens |= bit
        case .king: kings |= bit
        }
    }

    private mutating func clear(_ bit: UInt64) {
        let keep = ~bit
        white &= keep
        black &= keep
        pawns &= keep
        knights &= keep
        bishops &= keep
        rooks &= keep
        queens &= keep
        kings &= keep
    }

    public func applying(_ move: ChessMove) -> ChessPosition {
        let from = move.from.bit
        let to = move.to.bit
        guard let kind = kind(at: from) else {
            preconditionFailure("No piece on \(move.from)")
        }
        let side = sideToMove
        let isCapture = occupied & to != 0

        var next = self
        next.clear(from | to)
        next.place(ChessPiece(kind: move.promotion ?? kind, side: side), at: to)
        next.enPassantSquare = nil

        if kind == .pawn {
            if move.to == enPassantSquare {
                // The captured pawn is beside the start square, not on the target.
                next.clear(1 << UInt64(move.from.rank * 8 + move.to.file))
            } else if abs(move.to.index - move.from.index) == 16 {
                next.enPassantSquare = ChessSquare(index: (move.from.index + move.to.index) / 2)
            }
        } else if kind == .king, abs(move.to.file - move.from.file) == 2 {
            let home = move.from.rank * 8
            let kingside = move.to.file == 6
            next.clear(1 << UInt64(home + (kingside ? 7 : 0)))
            next.place(ChessPiece(kind: .rook, side: side), at: 1 << UInt64(home + (kingside ? 5 : 3)))
        }

        next.castlingRights.subtract(Self.rightsLost(touching: from | to))
        next.halfmoveClock = kind == .pawn || isCapture ? 0 : halfmoveClock + 1
        if side == .black { next.fullmoveNumber += 1 }
        next.sideToMove = side.opponent
        return next
    }

    /// Castling needs an unmoved king and rook, so any move from or to one of
    /// their home squares ends the matching rights.
    private static func rightsLost(touching squares: UInt64) -> CastlingRights {
        var lost: CastlingRights = []
        if squares & 0x0000_0000_0000_0090 != 0 { lost.insert(.whiteKingside) }
        if squares & 0x0000_0000_0000_0011 != 0 { lost.insert(.whiteQueenside) }
        if squares & 0x9000_0000_0000_0000 != 0 { lost.insert(.blackKingside) }
        if squares & 0x1100_0000_0000_0000 != 0 { lost.insert(.blackQueenside) }
        return lost
    }
}
