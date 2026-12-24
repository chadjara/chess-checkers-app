import GameCore
import SwiftUI

/// A board on screen: the pieces as drawn, the current selection, and marks.
/// Games, lessons, and puzzles each own one and decide what a move means.
@MainActor
@Observable
final class BoardModel<Position: GamePosition> {
    typealias Move = Position.Move

    private(set) var position: Position
    private(set) var legalMoves: [Move]
    private(set) var lastMove: Move?
    private(set) var selection = MoveSelection<Move>()
    /// Moves to pick between when the squares alone do not settle it (promotion).
    private(set) var choices: [Move] = []
    /// The pieces as drawn, which can trail the position while a jump plays out.
    private(set) var tracker: PieceTracker
    /// The piece that moved last, drawn above the others.
    private(set) var movingPiece: TrackedPiece.ID?
    /// The player whose pieces are at the bottom of the board.
    private(set) var bottomSide: Side
    /// While locked, touches do nothing.
    var isLocked = false {
        didSet { if isLocked { clearSelection() } }
    }
    /// A move to point out with an arrow.
    var arrow: Move?
    /// A square to point out.
    var spotlight: BoardPoint?

    /// Called with each complete, legal move the player makes.
    @ObservationIgnored var onMove: (Move) -> Void = { _ in }
    /// When set, taps go here instead of selecting pieces.
    var onTapSquare: ((BoardPoint) -> Void)?

    @ObservationIgnored private var playback: Task<Void, Never>?

    init(_ position: Position, lastMove: Move? = nil, bottomSide: Side) {
        self.position = position
        self.lastMove = lastMove
        self.bottomSide = bottomSide
        legalMoves = position.legalMoves()
        tracker = PieceTracker(position.layout)
    }

    var kind: GameKind { Position.kind }
    var targets: Set<BoardPoint> { selection.targets(in: legalMoves) }

    /// True when a checkers player has a jump and so must take it.
    var mustJump: Bool { legalMoves.contains { !$0.jumped.isEmpty } }

    /// The pieces that can jump, pointed out when jumping is required.
    var jumpers: Set<BoardPoint> {
        guard !isLocked, onTapSquare == nil else { return [] }
        return Set(legalMoves.filter { !$0.jumped.isEmpty }.map { $0.points[0] })
    }

    private var canTouch: Bool { playback == nil && choices.isEmpty && !isLocked }

    // MARK: Choosing a move

    func tap(_ point: BoardPoint) {
        guard canTouch else { return }
        if let onTapSquare { return onTapSquare(point) }
        let path = selection.path
        let routes = legalMoves.filter { $0.points.starts(with: path) }
        switch selection.tap(point, in: legalMoves) {
        case .selected, .cleared:
            putBack(from: path)
        case .continues:
            let step = path.count - 1
            animate {
                tracker.move(from: path[step], to: point)
                if let route = routes.first(where: { $0.points[path.count] == point }) {
                    tracker.remove(at: route.jumped[step])
                }
            }
        case .play(let move):
            onMove(move)
        case .choose(let moves):
            choices = moves
        }
    }

    /// Selects the piece under a drag. Returns false if it cannot move.
    func beginDrag(at point: BoardPoint) -> Bool {
        guard canTouch, onTapSquare == nil else { return false }
        if selection.path.last == point { return true }
        guard legalMoves.contains(where: { $0.points[0] == point }) else { return false }
        tap(point)
        return selection.path == [point]
    }

    func drop(at point: BoardPoint) {
        if targets.contains(point) { tap(point) }
    }

    func choose(_ move: Move) {
        choices = []
        onMove(move)
    }

    func cancelChoice() {
        choices = []
    }

    /// Drops the selection. Returns true if a jump was partway through.
    @discardableResult
    func clearSelection() -> Bool {
        let path = selection.path
        selection = MoveSelection()
        choices = []
        putBack(from: path)
        return path.count > 1
    }

    /// Returns a piece that was partway through a jump to where it started.
    private func putBack(from path: [BoardPoint]) {
        guard path.count > 1 else { return }
        animate { tracker.sync(to: position.layout, from: path.last, to: path.first) }
    }

    // MARK: Changing the position

    /// Plays a move on the board, one jump at a time. Afterward the board turns
    /// to `side` if given.
    func play(_ move: Move, thenTurnTo side: Side? = nil) {
        finishPlayback()
        // Steps of a jump that the player already made by hand are not repeated.
        let made = move.points.indices.dropLast().last { tracker.piece(at: move.points[$0]) != nil } ?? 0
        change(to: position.applying(move), lastMove: move)
        movingPiece = tracker.piece(at: move.points[made])?.id
        // The first step runs now, so a dropped piece settles from where it was let go.
        advance(move, step: made)
        let laterSteps = (made + 1)..<(move.points.count - 1)
        let turns = side != nil && side != bottomSide
        guard !laterSteps.isEmpty || turns else { return }
        playback = Task {
            for step in laterSteps {
                try? await Task.sleep(for: .milliseconds(230))
                if Task.isCancelled { return }
                advance(move, step: step)
            }
            if turns, let side {
                try? await Task.sleep(for: .milliseconds(450))
                if Task.isCancelled { return }
                turn(to: side)
            }
            playback = nil
        }
    }

    /// Shows another position. If `takingBack` is given, its piece slides home.
    func show(_ position: Position, lastMove: Move? = nil, takingBack move: Move? = nil) {
        finishPlayback()
        change(to: position, lastMove: lastMove)
        animate {
            tracker.sync(to: position.layout, from: move?.points.last, to: move?.points.first)
        }
    }

    func turn(to side: Side) {
        guard side != bottomSide else { return }
        animate { bottomSide = side }
    }

    private func change(to position: Position, lastMove: Move?) {
        self.position = position
        self.lastMove = lastMove
        legalMoves = position.legalMoves()
        selection = MoveSelection()
        choices = []
        arrow = nil
        spotlight = nil
    }

    private func advance(_ move: Move, step: Int) {
        let from = move.points[step]
        let to = move.points[step + 1]
        animate {
            if step == move.points.count - 2 {
                tracker.sync(to: position.layout, from: from, to: to)
            } else {
                tracker.move(from: from, to: to)
                tracker.remove(at: move.jumped[step])
            }
        }
    }

    private func finishPlayback() {
        guard playback != nil else { return }
        playback?.cancel()
        playback = nil
        tracker.sync(to: position.layout)
    }

    private func animate(_ change: () -> Void) {
        withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : .snappy(duration: 0.28), change)
    }
}
