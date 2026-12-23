/// Reading and writing FEN, the standard one-line text form of a position.
extension ChessPosition {
    private static let castlingLetters: [(Character, CastlingRights)] = [
        ("K", .whiteKingside), ("Q", .whiteQueenside), ("k", .blackKingside), ("q", .blackQueenside),
    ]

    public var notation: String {
        let rows = (0..<8).reversed().map { rank -> String in
            var row = ""
            var empty = 0
            for file in 0..<8 {
                guard let piece = self[ChessSquare(index: rank * 8 + file)] else {
                    empty += 1
                    continue
                }
                if empty > 0 { row += String(empty) }
                empty = 0
                let letter = piece.kind.rawValue
                row += piece.side == .white ? letter.uppercased() : letter
            }
            return empty > 0 ? row + String(empty) : row
        }
        let castling = Self.castlingLetters.filter { castlingRights.contains($0.1) }.map(\.0)
        return [
            rows.joined(separator: "/"),
            sideToMove == .white ? "w" : "b",
            castling.isEmpty ? "-" : String(castling),
            enPassantSquare?.description ?? "-",
            String(halfmoveClock),
            String(fullmoveNumber),
        ].joined(separator: " ")
    }

    public init(notation: String) throws {
        let fields = notation.split(separator: " ")
        guard fields.count == 6 else { throw PositionError("FEN needs six fields") }
        self.init()

        try readBoard(fields[0])

        switch fields[1] {
        case "w": sideToMove = .white
        case "b": sideToMove = .black
        default: throw PositionError("Unknown side to move")
        }

        if fields[2] != "-" {
            for letter in fields[2] {
                guard let right = Self.castlingLetters.first(where: { $0.0 == letter })?.1,
                      !castlingRights.contains(right)
                else { throw PositionError("Bad castling field") }
                castlingRights.insert(right)
            }
        }

        if fields[3] != "-" {
            guard let square = ChessSquare(fields[3]) else {
                throw PositionError("Bad en passant square")
            }
            enPassantSquare = square
        }

        guard let halfmoves = Int(fields[4]), halfmoves >= 0,
              let fullmoves = Int(fields[5]), fullmoves >= 1
        else { throw PositionError("Bad move counters") }
        halfmoveClock = halfmoves
        fullmoveNumber = fullmoves

        try validate()
    }

    private mutating func readBoard(_ field: Substring) throws {
        let rows = field.split(separator: "/", omittingEmptySubsequences: false)
        guard rows.count == 8 else { throw PositionError("The board needs eight ranks") }
        for (offset, row) in rows.enumerated() {
            var file = 0
            for character in row {
                if let gap = character.wholeNumberValue {
                    guard (1...8).contains(gap) else { throw PositionError("Bad gap in a rank") }
                    file += gap
                } else {
                    guard let kind = ChessPieceKind(rawValue: character.lowercased()),
                          let square = ChessSquare(file: file, rank: 7 - offset)
                    else { throw PositionError("Bad piece in a rank") }
                    let side: Side = character.isUppercase ? .white : .black
                    place(ChessPiece(kind: kind, side: side), at: square.bit)
                    file += 1
                }
            }
            guard file == 8 else { throw PositionError("Each rank needs eight squares") }
        }
    }

    /// Rejects positions the move generator could not handle correctly.
    private func validate() throws {
        guard (kings & white).nonzeroBitCount == 1, (kings & black).nonzeroBitCount == 1 else {
            throw PositionError("Each side needs exactly one king")
        }
        guard pawns & 0xFF00_0000_0000_00FF == 0 else {
            throw PositionError("Pawns cannot stand on the first or last rank")
        }
        guard !isInCheck(sideToMove.opponent) else {
            throw PositionError("The side that just moved is in check")
        }
        let homes: [(CastlingRights, king: UInt64, rook: UInt64, side: UInt64)] = [
            (.whiteKingside, 1 << 4, 1 << 7, white), (.whiteQueenside, 1 << 4, 1 << 0, white),
            (.blackKingside, 1 << 60, 1 << 63, black), (.blackQueenside, 1 << 60, 1 << 56, black),
        ]
        for home in homes where castlingRights.contains(home.0) {
            guard kings & home.side & home.king != 0, rooks & home.side & home.rook != 0 else {
                throw PositionError("Castling needs the king and rook at home")
            }
        }
        if let target = enPassantSquare {
            let whiteToMove = sideToMove == .white
            let passed = target.index + (whiteToMove ? -8 : 8)
            guard target.rank == (whiteToMove ? 5 : 2),
                  pawns & pieces(of: sideToMove.opponent) & (1 << UInt64(passed)) != 0,
                  occupied & target.bit == 0
            else { throw PositionError("No pawn has just passed the en passant square") }
        }
    }
}

/// Standard algebraic notation, the usual way to write moves down.
extension ChessPosition {
    public func text(for move: ChessMove) -> String {
        guard let piece = self[move.from] else { return move.notation }
        let next = applying(move)
        var text: String
        if piece.kind == .king, abs(move.to.file - move.from.file) == 2 {
            text = move.to.file == 6 ? "O-O" : "O-O-O"
        } else if piece.kind == .pawn {
            let captures = move.from.file != move.to.file
            text = captures ? "\(move.from.description.prefix(1))x\(move.to)" : "\(move.to)"
            if let promotion = move.promotion {
                text += "=" + promotion.rawValue.uppercased()
            }
        } else {
            text = piece.kind.rawValue.uppercased() + origin(of: move, piece: piece)
                + (self[move.to] == nil ? "" : "x") + "\(move.to)"
        }
        if next.isCheck { text += next.hasLegalMove ? "+" : "#" }
        return text
    }

    /// The file, rank, or square needed to tell apart two matching pieces that
    /// can both reach the target.
    private func origin(of move: ChessMove, piece: ChessPiece) -> String {
        let rivals = legalMoves().filter {
            $0.to == move.to && $0.from != move.from && self[$0.from] == piece
        }
        if rivals.isEmpty { return "" }
        let name = move.from.description
        if !rivals.contains(where: { $0.from.file == move.from.file }) { return String(name.prefix(1)) }
        if !rivals.contains(where: { $0.from.rank == move.from.rank }) { return String(name.suffix(1)) }
        return name
    }
}
