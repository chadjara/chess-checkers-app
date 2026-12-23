/// A playable checkers square, numbered 1-32 in the standard way. Dark starts
/// on 1-12 and moves toward 32; Light starts on 21-32.
public struct CheckersSquare: Hashable, Sendable, CustomStringConvertible {
    public let number: Int

    public init?(_ number: Int) {
        guard (1...32).contains(number) else { return nil }
        self.number = number
    }

    init(index: Int) {
        number = index + 1
    }

    public init?(_ point: BoardPoint) {
        guard (0..<8).contains(point.file), (0..<8).contains(point.rank),
              (point.file + point.rank).isMultiple(of: 2)
        else { return nil }
        number = point.rank * 4 + (7 - point.file) / 2 + 1
    }

    /// Where the square sits as seen from Dark's seat.
    public var point: BoardPoint {
        let rank = index / 4
        let column = index % 4 * 2 + (rank.isMultiple(of: 2) ? 1 : 0)
        return BoardPoint(file: 7 - column, rank: rank)
    }

    public var description: String { String(number) }

    var index: Int { number - 1 }
    var bit: UInt32 { 1 << UInt32(index) }
}

public struct CheckersPiece: Hashable, Sendable {
    public let side: Side
    public let isKing: Bool

    public init(side: Side, isKing: Bool) {
        self.side = side
        self.isKing = isKing
    }
}

/// A checkers move, listing every square the piece touches. A whole multi-jump
/// is one move, and different routes to the same square are different moves.
public struct CheckersMove: GameMove {
    public let path: [CheckersSquare]

    init(path: [CheckersSquare]) {
        self.path = path
    }

    /// Reads "11-15" for a plain move and "11x18x25" for jumps.
    public init?(notation: String) {
        let isJump = notation.contains("x")
        let parts = notation.split(separator: isJump ? "x" : "-", omittingEmptySubsequences: false)
        let squares = parts.compactMap { Int($0).flatMap { CheckersSquare($0) } }
        guard squares.count == parts.count, isJump ? squares.count >= 2 : squares.count == 2 else {
            return nil
        }
        let rowsPerStep = isJump ? 2 : 1
        for (a, b) in zip(squares, squares.dropFirst()) {
            guard abs(a.point.rank - b.point.rank) == rowsPerStep,
                  abs(a.point.file - b.point.file) == rowsPerStep
            else { return nil }
        }
        path = squares
    }

    public var from: CheckersSquare { path[0] }
    public var to: CheckersSquare { path[path.count - 1] }
    public var isJump: Bool { abs(path[0].point.rank - path[1].point.rank) == 2 }

    /// The squares of the pieces this move takes, in order.
    public var captured: [CheckersSquare] {
        guard isJump else { return [] }
        return zip(path, path.dropFirst()).compactMap { a, b in
            CheckersSquare(BoardPoint(
                file: (a.point.file + b.point.file) / 2,
                rank: (a.point.rank + b.point.rank) / 2
            ))
        }
    }

    public var points: [BoardPoint] { path.map(\.point) }
    public var jumped: [BoardPoint] { captured.map(\.point) }

    public var notation: String {
        path.map(\.description).joined(separator: isJump ? "x" : "-")
    }
}
