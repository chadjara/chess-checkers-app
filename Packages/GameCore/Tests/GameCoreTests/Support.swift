import GameCore

/// Counts every sequence of `depth` moves, the standard check of a move generator.
func perft<Position: GamePosition>(_ position: Position, depth: Int) -> Int {
    let moves = position.legalMoves()
    if depth == 1 { return moves.count }
    return moves.reduce(0) { $0 + perft(position.applying($1), depth: depth - 1) }
}

extension Game {
    /// Plays moves written as text, separated by spaces.
    mutating func play(_ line: String) throws {
        for text in line.split(separator: " ") {
            guard let move = Position.Move(notation: String(text)) else {
                throw GameError.illegalMove(String(text))
            }
            try play(move)
        }
    }

    init(_ notation: String, playing line: String = "") throws {
        try self.init(start: Position(notation: notation), playing: line)
    }

    init(start: Position, playing line: String) throws {
        self.init(start: start)
        try play(line)
    }

    var legalTexts: Set<String> { Set(legalMoves.map(\.notation)) }
}

/// A small repeatable random number generator, so failures can be reproduced.
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
