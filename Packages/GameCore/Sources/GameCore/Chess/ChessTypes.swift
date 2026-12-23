/// A chess square. Index 0 is a1, 7 is h1, and 63 is h8.
public struct ChessSquare: Hashable, Sendable, CustomStringConvertible {
    public let index: Int

    init(index: Int) {
        self.index = index
    }

    public init?(file: Int, rank: Int) {
        guard (0..<8).contains(file), (0..<8).contains(rank) else { return nil }
        index = rank * 8 + file
    }

    /// Reads names such as "e4".
    public init?(_ name: some StringProtocol) {
        let bytes = Array(name.utf8)
        guard bytes.count == 2 else { return nil }
        self.init(file: Int(bytes[0]) - 97, rank: Int(bytes[1]) - 49)
    }

    public var file: Int { index & 7 }
    public var rank: Int { index >> 3 }
    public var point: BoardPoint { BoardPoint(file: file, rank: rank) }

    public var description: String {
        String(UnicodeScalar(UInt8(97 + file))) + String(rank + 1)
    }

    var bit: UInt64 { 1 << UInt64(index) }
}

public enum ChessPieceKind: String, CaseIterable, Sendable {
    case pawn = "p"
    case knight = "n"
    case bishop = "b"
    case rook = "r"
    case queen = "q"
    case king = "k"

    public static let promotionChoices: [ChessPieceKind] = [.queen, .rook, .bishop, .knight]
}

extension ChessPieceKind {
    public var shape: PieceShape {
        switch self {
        case .pawn: .pawn
        case .knight: .knight
        case .bishop: .bishop
        case .rook: .rook
        case .queen: .queen
        case .king: .king
        }
    }
}

public struct ChessPiece: Hashable, Sendable {
    public let kind: ChessPieceKind
    public let side: Side

    public init(kind: ChessPieceKind, side: Side) {
        self.kind = kind
        self.side = side
    }
}

/// A chess move. Castling is written as the king's two-square move.
public struct ChessMove: GameMove {
    public let from: ChessSquare
    public let to: ChessSquare
    public let promotion: ChessPieceKind?

    public init(from: ChessSquare, to: ChessSquare, promotion: ChessPieceKind? = nil) {
        self.from = from
        self.to = to
        self.promotion = promotion
    }

    /// Reads coordinate notation such as "e2e4" or "a7a8q".
    public init?(notation: String) {
        guard notation.count == 4 || notation.count == 5,
              let from = ChessSquare(notation.prefix(2)),
              let to = ChessSquare(notation.dropFirst(2).prefix(2))
        else { return nil }
        var promotion: ChessPieceKind?
        if notation.count == 5 {
            guard let kind = ChessPieceKind(rawValue: String(notation.suffix(1))),
                  ChessPieceKind.promotionChoices.contains(kind)
            else { return nil }
            promotion = kind
        }
        self.init(from: from, to: to, promotion: promotion)
    }

    public var points: [BoardPoint] { [from.point, to.point] }

    public var notation: String {
        "\(from)\(to)\(promotion?.rawValue ?? "")"
    }
}

public struct CastlingRights: OptionSet, Hashable, Sendable {
    public let rawValue: UInt8

    public init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    public static let whiteKingside = CastlingRights(rawValue: 1)
    public static let whiteQueenside = CastlingRights(rawValue: 2)
    public static let blackKingside = CastlingRights(rawValue: 4)
    public static let blackQueenside = CastlingRights(rawValue: 8)
    public static let all: CastlingRights = [
        .whiteKingside, .whiteQueenside, .blackKingside, .blackQueenside,
    ]
}
