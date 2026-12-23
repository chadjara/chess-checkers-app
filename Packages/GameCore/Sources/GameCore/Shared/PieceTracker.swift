/// A piece with an identity that lasts as it moves, so the board can animate it.
public struct TrackedPiece: Identifiable, Hashable, Sendable {
    public let id: Int
    public internal(set) var piece: BoardPiece
    public internal(set) var point: BoardPoint
}

/// Follows each piece from one position to the next.
public struct PieceTracker: Sendable {
    /// Always in the same order, so views stay stable.
    public private(set) var pieces: [TrackedPiece] = []
    private var nextID = 0

    public init(_ layout: [BoardPoint: BoardPiece]) {
        sync(to: layout)
    }

    public func piece(at point: BoardPoint) -> TrackedPiece? {
        pieces.first { $0.point == point }
    }

    /// Moves one piece without changing any other.
    public mutating func move(from: BoardPoint, to: BoardPoint) {
        guard let index = pieces.firstIndex(where: { $0.point == from }) else { return }
        pieces[index].point = to
    }

    public mutating func remove(at point: BoardPoint) {
        pieces.removeAll { $0.point == point }
    }

    /// Matches the pieces to `layout`, keeping as many identities as possible.
    /// `from` and `to` name the piece that moved, if one did.
    public mutating func sync(
        to layout: [BoardPoint: BoardPiece], from: BoardPoint? = nil, to: BoardPoint? = nil
    ) {
        var open = layout
        var unmatched = pieces
        var matched: [TrackedPiece] = []

        func take(_ index: Int, to point: BoardPoint) {
            guard let piece = open.removeValue(forKey: point) else { return }
            var tracked = unmatched.remove(at: index)
            tracked.piece = piece
            tracked.point = point
            matched.append(tracked)
        }

        if let from, let to, let target = open[to],
           let index = unmatched.firstIndex(where: { $0.point == from && $0.piece.side == target.side }) {
            take(index, to: to)
        }
        // Pieces that stayed put, including one that was just crowned.
        for index in unmatched.indices.reversed()
        where open[unmatched[index].point]?.side == unmatched[index].piece.side {
            take(index, to: unmatched[index].point)
        }
        // Pieces that moved along with another, such as a castling rook.
        for index in unmatched.indices.reversed() {
            if let point = open.first(where: { $0.value == unmatched[index].piece })?.key {
                take(index, to: point)
            }
        }
        // Pieces that appeared, as when a capture is undone.
        let arrivals = open.sorted { ($0.key.rank, $0.key.file) < ($1.key.rank, $1.key.file) }
        for (point, piece) in arrivals {
            matched.append(TrackedPiece(id: nextID, piece: piece, point: point))
            nextID += 1
        }
        pieces = matched.sorted { $0.id < $1.id }
    }
}
