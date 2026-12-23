public enum GameError: Error, Equatable {
    case illegalMove(String)
    case gameOver
    case wrongGame(GameKind)
    case unsupportedVersion(Int)
}

/// A game in progress or finished: a starting position plus the moves played.
public struct Game<Position: GamePosition>: Sendable {
    /// Every position so far, starting with the initial one.
    public private(set) var positions: [Position]
    public private(set) var moves: [Position.Move] = []
    public private(set) var resignedBy: Side?
    public private(set) var outcome: GameOutcome?

    private var repetitionKeys: [Position]

    public init(start: Position = .initial) {
        positions = [start]
        repetitionKeys = [start.repetitionKey]
        updateOutcome()
    }

    public var start: Position { positions[0] }
    public var position: Position { positions[positions.count - 1] }
    public var isOver: Bool { outcome != nil }
    public var canUndo: Bool { resignedBy != nil || !moves.isEmpty }

    /// The moves available now. Empty once the game is over for any reason.
    public var legalMoves: [Position.Move] {
        isOver ? [] : position.legalMoves()
    }

    /// The moves so far, as players write them.
    public var moveTexts: [String] {
        zip(positions, moves).map { $0.text(for: $1) }
    }

    /// The pieces `side` has taken, in order.
    public func captures(by side: Side) -> [BoardPiece] {
        zip(positions, positions.dropFirst()).flatMap { before, after -> [BoardPiece] in
            guard before.sideToMove == side else { return [] }
            // Only a capture can change the pieces of the player who is not moving.
            let remaining = after.layout
            return before.layout
                .filter { $0.value.side != side && remaining[$0.key] != $0.value }
                .map(\.value)
        }
    }

    public mutating func play(_ move: Position.Move) throws {
        guard !isOver else { throw GameError.gameOver }
        guard position.legalMoves().contains(move) else {
            throw GameError.illegalMove(move.notation)
        }
        let next = position.applying(move)
        moves.append(move)
        positions.append(next)
        repetitionKeys.append(next.repetitionKey)
        updateOutcome()
    }

    public mutating func resign(_ side: Side) throws {
        guard !isOver else { throw GameError.gameOver }
        resignedBy = side
        updateOutcome()
    }

    /// Takes back the last action: a resignation if there was one, otherwise
    /// the last move. Returns false when there is nothing to take back.
    @discardableResult
    public mutating func undo() -> Bool {
        guard canUndo else { return false }
        if resignedBy != nil {
            resignedBy = nil
        } else {
            moves.removeLast()
            positions.removeLast()
            repetitionKeys.removeLast()
        }
        updateOutcome()
        return true
    }

    /// Starts again from the same starting position.
    public mutating func restart() {
        self = Game(start: start)
    }

    private mutating func updateOutcome() {
        if let resignedBy {
            outcome = .win(resignedBy.opponent, .resignation)
            return
        }
        let current = repetitionKeys[repetitionKeys.count - 1]
        let repetitions = repetitionKeys.reduce(0) { $0 + ($1 == current ? 1 : 0) }
        outcome = position.outcome(repetitions: repetitions)
    }
}
