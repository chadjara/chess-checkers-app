import Foundation

public struct SearchLimits: Sendable {
    public var depth: Int
    public var nodes: Int
    public var time: Duration?
    /// Whether to follow captures past the depth limit before judging.
    public var followsCaptures: Bool

    public init(depth: Int = 60, nodes: Int = .max, time: Duration? = nil, followsCaptures: Bool = true) {
        self.depth = depth
        self.nodes = nodes
        self.time = time
        self.followsCaptures = followsCaptures
    }
}

public struct SearchResult<Move: GameMove>: Sendable {
    public let move: Move
    public let score: Int
    /// The expected moves, starting with `move`.
    public let line: [Move]
    public let depth: Int
    public let nodes: Int
}

/// An alpha-beta search with iterative deepening, shared by both games.
///
/// It stops early when its task is cancelled, so the app can drop a search the
/// moment the player leaves or takes back a move.
public final class Search<Position: EnginePosition> {
    public typealias Move = Position.Move

    private struct Entry {
        enum Bound: UInt8 { case exact, lower, upper }
        var key: UInt64 = 0
        var move: Int32 = -1
        var score: Int32 = 0
        var depth: Int16 = -1
        var bound = Bound.exact
    }

    private static var tableSize: Int { 1 << 17 }

    private var limits = SearchLimits()
    private var table = [Entry](repeating: Entry(), count: Search.tableSize)
    private var killers = [Int](repeating: -1, count: 256)
    private var history = [Int](repeating: 0, count: 4096)
    /// Fingerprints of the game so far and of the line being searched.
    private var path: [UInt64] = []
    private var nodes = 0
    private var stopped = false
    private var deadline: ContinuousClock.Instant?

    public init() {}

    /// Finds the best move. `earlier` holds the positions already played, so
    /// the search can see draws by repetition. Returns nil without legal moves,
    /// or when stopped before finishing even the first pass.
    public func bestMove(
        in position: Position, after earlier: [Position] = [], limits: SearchLimits
    ) -> SearchResult<Move>? {
        prepare(earlier, limits)
        var moves = position.legalMoves()
        guard !moves.isEmpty else { return nil }
        var best: SearchResult<Move>?

        for depth in 1...max(1, limits.depth) {
            var alpha = -EngineScore.infinity
            var leader: Move?
            path.append(position.engineHash)
            for (index, move) in moves.enumerated() {
                guard let next = position.playing(move) else { continue }
                var score: Int
                if index == 0 {
                    score = -search(next, depth - 1, 1, -EngineScore.infinity, -alpha)
                } else {
                    score = -search(next, depth - 1, 1, -alpha - 1, -alpha)
                    if score > alpha, !stopped {
                        score = -search(next, depth - 1, 1, -EngineScore.infinity, -alpha)
                    }
                }
                if stopped { break }
                if score > alpha {
                    alpha = score
                    leader = move
                }
            }
            path.removeLast()
            guard let leader else { break }
            // A partly finished pass still improves on the last one, because the
            // previous best move is always searched first.
            best = SearchResult(
                move: leader, score: alpha, line: line(from: position, starting: leader),
                depth: depth, nodes: nodes
            )
            if stopped { break }
            moves.removeAll { $0 == leader }
            moves.insert(leader, at: 0)
            if let end = EngineScore.pliesToEnd(alpha), end <= depth { break }
            if moves.count == 1, limits.time != nil { break }
        }
        return best
    }

    /// Scores every legal move exactly, for choosing among several.
    public func scoreMoves(
        in position: Position, after earlier: [Position] = [], limits: SearchLimits
    ) -> [(move: Move, score: Int)] {
        prepare(earlier, limits)
        path.append(position.engineHash)
        var scores: [(move: Move, score: Int)] = []
        for move in position.legalMoves() {
            guard let next = position.playing(move) else { continue }
            let score = -search(next, limits.depth - 1, 1, -EngineScore.infinity, EngineScore.infinity)
            if stopped { break }
            scores.append((move, score))
        }
        return scores
    }

    private func prepare(_ earlier: [Position], _ limits: SearchLimits) {
        self.limits = limits
        path = earlier.map(\.engineHash)
        nodes = 0
        stopped = false
        deadline = limits.time.map { ContinuousClock.now + $0 }
        table = [Entry](repeating: Entry(), count: Self.tableSize)
        killers = [Int](repeating: -1, count: 256)
        history = [Int](repeating: 0, count: 4096)
    }

    private func countNode() {
        nodes += 1
        if nodes >= limits.nodes {
            stopped = true
        } else if nodes & 1023 == 0 {
            if Task.isCancelled { stopped = true }
            if let deadline, ContinuousClock.now >= deadline { stopped = true }
        }
    }

    private func search(
        _ position: Position, _ depth: Int, _ ply: Int, _ alphaStart: Int, _ betaStart: Int,
        canPass: Bool = true
    ) -> Int {
        let key = position.engineHash
        if position.isDrawnNow {
            // A finished game beats a draw count.
            return position.legalMoves().isEmpty ? position.scoreWithoutMoves(ply: ply) : 0
        }
        if path.suffix(position.reversibleMoves).contains(key) { return 0 }

        // A win already found nearer the root cannot be improved on here.
        var alpha = max(alphaStart, -EngineScore.win + ply)
        let beta = min(betaStart, EngineScore.win - ply)
        if alpha >= beta { return alpha }

        let isForced = position.isForced
        if (depth <= 0 && !(isForced && limits.followsCaptures)) || ply >= 120 {
            return limits.followsCaptures
                ? settle(position, ply, alpha, beta)
                : position.legalMoves().isEmpty ? position.scoreWithoutMoves(ply: ply) : position.evaluation
        }
        countNode()
        if stopped { return 0 }

        let slot = Int(truncatingIfNeeded: key & UInt64(Self.tableSize - 1))
        let entry = table[slot]
        var preferred = -1
        if entry.key == key {
            preferred = Int(entry.move)
            if Int(entry.depth) >= depth {
                let score = Self.fromTable(Int(entry.score), ply)
                switch entry.bound {
                case .exact: return score
                case .lower where score >= beta: return score
                case .upper where score <= alpha: return score
                default: break
                }
            }
        }

        // If passing would still be too good, the real move certainly is.
        if canPass, depth >= 3, !isForced, limits.followsCaptures, abs(beta) < EngineScore.certainty,
           position.evaluation >= beta, let passed = position.passed {
            path.append(key)
            let score = -search(passed, depth - 3, ply + 1, -beta, -beta + 1, canPass: false)
            path.removeLast()
            if stopped { return 0 }
            if score >= beta, score < EngineScore.certainty { return beta }
        }

        let moves = ordered(position.engineMoves(noisyOnly: false), of: position, preferred, ply)
        let windowBottom = alpha
        var best = -EngineScore.infinity
        var bestIndex = -1
        var searched = 0
        path.append(key)
        defer { path.removeLast() }

        for move in moves {
            guard let next = position.playing(move) else { continue }
            let index = Position.index(of: move)
            let isQuiet = !position.isNoisy(move)
            let nextDepth = isForced ? max(depth, 0) : depth - 1
            var score: Int
            if searched == 0 {
                score = -search(next, nextDepth, ply + 1, -beta, -alpha)
            } else {
                // Later quiet moves rarely matter, so look at them less deeply first.
                let reduction = searched >= 4 && depth >= 3 && isQuiet && !isForced ? 1 : 0
                score = -search(next, nextDepth - reduction, ply + 1, -alpha - 1, -alpha)
                if score > alpha, !stopped, reduction > 0 || score < beta {
                    score = -search(next, nextDepth, ply + 1, -beta, -alpha)
                }
            }
            if stopped { return 0 }
            searched += 1
            if score > best {
                best = score
                bestIndex = index
            }
            alpha = max(alpha, score)
            if alpha >= beta {
                if isQuiet {
                    killers[ply * 2 + 1] = killers[ply * 2]
                    killers[ply * 2] = index
                    history[index] += depth * depth
                }
                break
            }
        }
        if searched == 0 { return position.scoreWithoutMoves(ply: ply) }

        table[slot] = Entry(
            key: key, move: Int32(bestIndex), score: Int32(Self.toTable(best, ply)), depth: Int16(max(depth, 0)),
            bound: best >= beta ? .lower : best > windowBottom ? .exact : .upper
        )
        return best
    }

    /// Plays out captures until the position is calm enough to judge.
    private func settle(_ position: Position, _ ply: Int, _ alphaStart: Int, _ beta: Int) -> Int {
        countNode()
        if stopped { return 0 }
        var alpha = alphaStart
        let isForced = position.isForced
        var best = -EngineScore.infinity
        if !isForced || ply >= 120 {
            best = position.evaluation
            if best >= beta || ply >= 120 { return best }
            alpha = max(alpha, best)
        }
        var hasMove = !isForced
        for move in ordered(position.engineMoves(noisyOnly: !isForced), of: position, -1, ply) {
            guard let next = position.playing(move) else { continue }
            hasMove = true
            let score = -settle(next, ply + 1, -beta, -alpha)
            if stopped { return 0 }
            best = max(best, score)
            alpha = max(alpha, score)
            if alpha >= beta { break }
        }
        return hasMove ? best : position.scoreWithoutMoves(ply: ply)
    }

    /// Puts the remembered best move first, then captures in the order given,
    /// then quiet moves that have worked elsewhere.
    private func ordered(
        _ moves: [Move], of position: Position, _ preferred: Int, _ ply: Int
    ) -> [Move] {
        guard moves.count > 1 else { return moves }
        let first = killers[min(ply, 127) * 2]
        let second = killers[min(ply, 127) * 2 + 1]
        var ranked: [(rank: Int, offset: Int)] = []
        ranked.reserveCapacity(moves.count)
        for (offset, move) in moves.enumerated() {
            let index = Position.index(of: move)
            let rank = index == preferred ? Int.max
                // Noisy moves come first, in the order the position listed them.
                : position.isNoisy(move) ? (1 << 50) - offset
                : index == first ? 1 << 40
                : index == second ? 1 << 39
                : min(history[index], 1 << 30)
            ranked.append((rank, offset))
        }
        ranked.sort { $0.rank != $1.rank ? $0.rank > $1.rank : $0.offset < $1.offset }
        return ranked.map { moves[$0.offset] }
    }

    /// Follows the remembered best moves to show the expected line.
    private func line(from position: Position, starting move: Move) -> [Move] {
        var line = [move]
        var current = position.applying(move)
        var seen: Set<UInt64> = [position.engineHash]
        while line.count < 12, seen.insert(current.engineHash).inserted {
            let entry = table[Int(truncatingIfNeeded: current.engineHash & UInt64(Self.tableSize - 1))]
            guard entry.key == current.engineHash,
                  let next = current.legalMoves().first(where: { Position.index(of: $0) == Int(entry.move) })
            else { break }
            line.append(next)
            current = current.applying(next)
        }
        return line
    }

    // Wins are stored by distance from the stored position, not from the root.
    private static func toTable(_ score: Int, _ ply: Int) -> Int {
        score > EngineScore.certainty ? score + ply : score < -EngineScore.certainty ? score - ply : score
    }

    private static func fromTable(_ score: Int, _ ply: Int) -> Int {
        score > EngineScore.certainty ? score - ply : score < -EngineScore.certainty ? score + ply : score
    }
}
