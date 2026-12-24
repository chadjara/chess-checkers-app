/// What the search needs to know about a game, beyond its rules.
///
/// Scores are in hundredths of a pawn (or of a regular checker) and are always
/// from the point of view of the player to move.
public protocol EnginePosition: GamePosition {
    /// A fingerprint of everything that matters for repetition.
    var engineHash: UInt64 { get }

    /// How good the position looks without searching.
    var evaluation: Int { get }

    /// Moves to search, with captures in the order they should be tried. In chess some may leave the king in
    /// check; `playing` returns nil for those.
    func engineMoves(noisyOnly: Bool) -> [Move]
    func playing(_ move: Move) -> Self?

    /// True when the player must answer something at once: a check in chess or
    /// an available jump in checkers.
    var isForced: Bool { get }

    /// How many moves back a repeat of this position could be.
    var reversibleMoves: Int { get }

    /// True for a draw that needs no history: bare kings or a full draw count.
    var isDrawnNow: Bool { get }

    /// The score of having no legal moves, `ply` moves from the root.
    func scoreWithoutMoves(ply: Int) -> Int

    /// True for a move that captures or promotes.
    func isNoisy(_ move: Move) -> Bool

    /// A small number that identifies a move's start and end squares.
    static func index(of move: Move) -> Int

    /// The position if the player could pass, or nil when passing makes no sense.
    var passed: Self? { get }

    /// How each difficulty level plays this game.
    static func style(for level: Difficulty) -> PlayingStyle
}

public enum EngineScore {
    /// The score of winning on the spot. Winning later scores slightly less.
    public static let win = 30_000
    static let infinity = 32_000
    /// Anything beyond this is a forced win or loss, not an estimate.
    static let certainty = 29_000

    /// The number of single moves until a forced end, or nil for an estimate.
    public static func pliesToEnd(_ score: Int) -> Int? {
        abs(score) > certainty ? win - abs(score) : nil
    }
}

extension UInt64 {
    /// Folds one value into a running hash.
    @inline(__always)
    func mixed(with value: UInt64) -> UInt64 {
        var hash = (self ^ value) &* 0x9FB2_1C65_1E98_DF25
        hash ^= hash >> 32
        return hash &* 0xD6E8_FEB8_6659_FD93
    }
}
