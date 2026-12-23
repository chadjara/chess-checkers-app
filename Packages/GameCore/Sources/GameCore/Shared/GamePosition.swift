/// The two games in the app.
public enum GameKind: String, Codable, CaseIterable, Sendable {
    case chess
    case checkers
}

/// A player. `first` always moves first: White in chess, Dark in checkers.
public enum Side: String, Codable, CaseIterable, Sendable {
    case first
    case second

    public static let white = Side.first
    public static let black = Side.second
    public static let dark = Side.first
    public static let light = Side.second

    public var opponent: Side { self == .first ? .second : .first }
}

/// A board location shared by both games, seen from the first player's seat:
/// file 0 is on the left and rank 0 is the row nearest that player.
public struct BoardPoint: Hashable, Sendable {
    public let file: Int
    public let rank: Int

    public init(file: Int, rank: Int) {
        self.file = file
        self.rank = rank
    }
}

/// What a piece looks like, across both games.
public enum PieceShape: String, CaseIterable, Sendable {
    case pawn, knight, bishop, rook, queen, king
    case checker, crownedChecker
}

/// A piece as the board draws it.
public struct BoardPiece: Hashable, Sendable {
    public let shape: PieceShape
    public let side: Side

    public init(shape: PieceShape, side: Side) {
        self.shape = shape
        self.side = side
    }
}

/// How a game ended.
public enum GameOutcome: Hashable, Sendable {
    public enum WinReason: String, Sendable {
        case checkmate
        case noLegalMoves
        case resignation
    }

    public enum DrawReason: String, Sendable {
        case stalemate
        case repetition
        case fiftyMoveRule
        case fortyMoveRule
        case insufficientMaterial
    }

    case win(Side, WinReason)
    case draw(DrawReason)
}

/// A move that can be written as text and read back.
public protocol GameMove: Hashable, Sendable {
    var notation: String { get }
    init?(notation: String)

    /// Every square the piece visits, from its start to its final square.
    var points: [BoardPoint] { get }
    /// The squares jumped over, one for each step. Empty when nothing is jumped.
    var jumped: [BoardPoint] { get }
}

extension GameMove {
    public var jumped: [BoardPoint] { [] }
}

/// An immutable position that knows its own rules.
public protocol GamePosition: Hashable, Sendable {
    associatedtype Move: GameMove

    static var kind: GameKind { get }
    static var initial: Self { get }

    /// A lossless text form, used for saved games and data files.
    var notation: String { get }
    init(notation: String) throws

    var sideToMove: Side { get }

    /// What players call a square, or nil for one the game does not use.
    static func name(of point: BoardPoint) -> String?

    /// The king now in check, if the game has check.
    var checkedKing: BoardPoint? { get }

    /// Every piece on the board.
    var layout: [BoardPoint: BoardPiece] { get }

    /// A legal move as players write it, such as "Nf3" or "11-15".
    func text(for move: Move) -> String

    /// Every legal move, ignoring draws that depend on the game's history.
    func legalMoves() -> [Move]

    /// The position after `move`, which must come from `legalMoves()`.
    func applying(_ move: Move) -> Self

    /// This position with everything that is irrelevant to repetition removed.
    /// Two positions count as repeated when their keys are equal.
    var repetitionKey: Self { get }

    /// The result, if the game is over. `repetitions` is how many times this
    /// position has occurred so far, including now.
    func outcome(repetitions: Int) -> GameOutcome?
}

extension GamePosition {
    public var checkedKing: BoardPoint? { nil }
}

/// Why a position's text form could not be read.
public struct PositionError: Error, Equatable, CustomStringConvertible {
    public let description: String

    init(_ description: String) {
        self.description = description
    }
}

/// Calls `body` with the index of each set bit, lowest first.
@inline(__always)
func forEachBit<Bits: FixedWidthInteger>(in bits: Bits, _ body: (Int) -> Void) {
    var remaining = bits
    while remaining != 0 {
        body(remaining.trailingZeroBitCount)
        remaining &= remaining - 1
    }
}
