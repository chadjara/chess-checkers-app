/// Attack tables, computed once. Sets of squares are 64-bit masks in which
/// bit n stands for the square with index n.
enum ChessAttacks {
    static let knight = stepTable([(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)])
    static let king = stepTable([(0, 1), (1, 1), (1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1)])
    static let whitePawn = stepTable([(-1, 1), (1, 1)])
    static let blackPawn = stepTable([(-1, -1), (1, -1)])

    static func pawn(_ side: Side, _ square: Int) -> UInt64 {
        side == .white ? whitePawn[square] : blackPawn[square]
    }

    static func bishop(_ square: Int, occupied: UInt64) -> UInt64 {
        slide(square, 0, occupied, ascending: true) | slide(square, 1, occupied, ascending: true)
            | slide(square, 2, occupied, ascending: false) | slide(square, 3, occupied, ascending: false)
    }

    static func rook(_ square: Int, occupied: UInt64) -> UInt64 {
        slide(square, 4, occupied, ascending: true) | slide(square, 5, occupied, ascending: true)
            | slide(square, 6, occupied, ascending: false) | slide(square, 7, occupied, ascending: false)
    }

    /// Directions 0-3 are diagonal and 4-7 are straight. Within each group the
    /// first two lead to higher square indexes and the last two to lower ones.
    private static let directions = [
        (1, 1), (-1, 1), (1, -1), (-1, -1),
        (0, 1), (1, 0), (0, -1), (-1, 0),
    ]

    /// `rays[square * 8 + direction]` holds every square that way on an empty board.
    private static let rays: [UInt64] = (0..<64).flatMap { square in
        directions.map { step in
            var ray: UInt64 = 0
            var file = square & 7 + step.0
            var rank = square >> 3 + step.1
            while let target = ChessSquare(file: file, rank: rank) {
                ray |= target.bit
                file += step.0
                rank += step.1
            }
            return ray
        }
    }

    /// The squares seen in one direction, up to and including the first blocker.
    private static func slide(
        _ square: Int, _ direction: Int, _ occupied: UInt64, ascending: Bool
    ) -> UInt64 {
        let ray = rays[square * 8 + direction]
        let blockers = ray & occupied
        guard blockers != 0 else { return ray }
        let first = ascending ? blockers.trailingZeroBitCount : 63 - blockers.leadingZeroBitCount
        return ray & ~rays[first * 8 + direction]
    }

    private static func stepTable(_ steps: [(Int, Int)]) -> [UInt64] {
        (0..<64).map { square in
            steps.reduce(0) { mask, step in
                let target = ChessSquare(file: square & 7 + step.0, rank: square >> 3 + step.1)
                return mask | (target?.bit ?? 0)
            }
        }
    }
}
