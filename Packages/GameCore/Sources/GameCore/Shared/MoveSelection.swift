/// Turns taps on squares into a move, for either game.
///
/// Most moves take two taps. A checkers multi-jump finishes by itself once only
/// one route is left, so extra taps are needed only where the route branches.
public struct MoveSelection<Move: GameMove>: Hashable, Sendable {
    public enum Result: Hashable, Sendable {
        /// A piece is now selected.
        case selected
        /// Nothing is selected.
        case cleared
        /// Part of a multi-jump is chosen, and the player must pick the rest.
        case continues
        /// The move is complete.
        case play(Move)
        /// The squares are settled, but the player must pick between these moves.
        case choose([Move])
    }

    /// The squares chosen so far. The first holds the selected piece.
    public private(set) var path: [BoardPoint] = []

    public init() {}

    public var isEmpty: Bool { path.isEmpty }

    /// The squares that can be chosen next.
    public func targets(in moves: [Move]) -> Set<BoardPoint> {
        let candidates = candidates(in: moves)
        let next = candidates.map { $0.points[path.count] }
        let last = candidates.compactMap(\.points.last)
        return Set((next + last).filter { !matches(for: $0, in: candidates).isEmpty })
    }

    public mutating func tap(_ point: BoardPoint, in moves: [Move]) -> Result {
        let matches = matches(for: point, in: candidates(in: moves))
        if let first = matches.first {
            guard matches.allSatisfy({ $0.points == first.points }) else {
                path.append(point)
                return .continues
            }
            path = []
            return matches.count == 1 ? .play(first) : .choose(matches)
        }
        let isDeselecting = path == [point]
        path = []
        guard !isDeselecting, moves.contains(where: { $0.points[0] == point }) else {
            return .cleared
        }
        path = [point]
        return .selected
    }

    /// The moves that begin with the squares chosen so far.
    private func candidates(in moves: [Move]) -> [Move] {
        guard !path.isEmpty else { return [] }
        return moves.filter { $0.points.count > path.count && $0.points.starts(with: path) }
    }

    /// The moves meant by choosing `point`: those that go there next, or else
    /// the only route that finishes there.
    private func matches(for point: BoardPoint, in candidates: [Move]) -> [Move] {
        let next = candidates.filter { $0.points[path.count] == point }
        if !next.isEmpty { return next }
        guard point != path.last else { return [] }
        let finishing = candidates.filter { $0.points.last == point }
        return Set(finishing.map(\.points)).count == 1 ? finishing : []
    }
}
