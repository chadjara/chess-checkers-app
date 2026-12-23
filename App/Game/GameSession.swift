import GameCore
import SwiftUI

/// The "turn the board" preference for two players sharing a device.
enum BoardTurning {
    static let key = "turnsBoardAfterEachMove"
}

/// A two-player game on screen: the rules, the current selection, and the
/// pieces as they are drawn while they move.
@MainActor
@Observable
final class GameSession<Position: GamePosition> {
    typealias Move = Position.Move

    private(set) var game: Game<Position>
    private(set) var legalMoves: [Move]
    private(set) var selection = MoveSelection<Move>()
    /// Moves to pick between when the squares alone do not settle it (promotion).
    private(set) var choices: [Move] = []
    /// The pieces as drawn, which can trail the game while a jump plays out.
    private(set) var tracker: PieceTracker
    /// The piece that moved last, drawn above the others.
    private(set) var movingPiece: TrackedPiece.ID?
    /// The player whose pieces are at the bottom of the board.
    private(set) var bottomSide = Side.first
    private(set) var saveFailed = false

    var turnsBoard: Bool {
        didSet {
            UserDefaults.standard.set(turnsBoard, forKey: BoardTurning.key)
            animate { updateBottomSide() }
        }
    }

    @ObservationIgnored private let saves: SavedGames
    @ObservationIgnored private var playback: Task<Void, Never>?

    init(_ game: Game<Position>, saves: SavedGames) {
        self.game = game
        self.saves = saves
        legalMoves = game.legalMoves
        tracker = PieceTracker(game.position.layout)
        turnsBoard = UserDefaults.standard.bool(forKey: BoardTurning.key)
        updateBottomSide()
        save()
    }

    // MARK: What the board shows

    var kind: GameKind { Position.kind }
    var targets: Set<BoardPoint> { selection.targets(in: legalMoves) }
    var lastMove: Move? { game.moves.last }

    /// True when a checkers player has a jump and so must take it.
    var mustJump: Bool { legalMoves.contains { !$0.jumped.isEmpty } }

    /// The pieces that can jump, pointed out when jumping is required.
    var jumpers: Set<BoardPoint> {
        Set(legalMoves.filter { !$0.jumped.isEmpty }.map { $0.points[0] })
    }

    var status: String {
        if let outcome = game.outcome { return outcome.title(in: kind) }
        let player = kind.name(of: game.position.sideToMove)
        if game.position.checkedKing != nil { return String(localized: "\(player) is in check") }
        if mustJump { return String(localized: "\(player) must jump") }
        return String(localized: "\(player) to move")
    }

    // MARK: Choosing a move

    func tap(_ point: BoardPoint) {
        guard playback == nil, choices.isEmpty else { return }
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
            play(move, stepsShown: path.count - 1)
        case .choose(let moves):
            choices = moves
        }
    }

    /// Selects the piece under a drag. Returns false if it cannot move.
    func beginDrag(at point: BoardPoint) -> Bool {
        guard playback == nil, choices.isEmpty else { return false }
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
        play(move, stepsShown: 0)
    }

    func cancelChoice() {
        choices = []
    }

    /// Returns a piece that was partway through a jump to where it started.
    private func putBack(from path: [BoardPoint]) {
        guard path.count > 1 else { return }
        animate { tracker.sync(to: game.position.layout, from: path.last, to: path.first) }
    }

    // MARK: Changing the game

    func undo() {
        let path = selection.path
        stopPlayback()
        guard path.count < 2 else {
            // Partway through a jump, undo takes back only the unfinished jump.
            selection = MoveSelection()
            putBack(from: path)
            return
        }
        let move = game.resignedBy == nil ? game.moves.last : nil
        guard game.undo() else { return }
        gameChanged()
        animate {
            tracker.sync(to: game.position.layout, from: move?.points.last, to: move?.points.first)
            updateBottomSide()
        }
    }

    func resign() {
        let path = selection.path
        stopPlayback()
        guard (try? game.resign(game.position.sideToMove)) != nil else { return }
        gameChanged()
        putBack(from: path)
    }

    func restart() {
        stopPlayback()
        game.restart()
        gameChanged()
        animate {
            tracker.sync(to: game.position.layout)
            updateBottomSide()
        }
    }

    private func play(_ move: Move, stepsShown: Int) {
        do {
            try game.play(move)
        } catch {
            assertionFailure("The board offered an illegal move: \(error)")
            return
        }
        gameChanged()
        show(move, from: stepsShown)
        AccessibilityNotification.Announcement(status).post()
    }

    private func gameChanged() {
        selection = MoveSelection()
        choices = []
        legalMoves = game.legalMoves
        save()
    }

    private func save() {
        saveFailed = !saves.save(game)
    }

    // MARK: Animation

    /// Plays a move on the board, one jump at a time, then turns the board.
    private func show(_ move: Move, from firstStep: Int) {
        movingPiece = tracker.piece(at: move.points[firstStep])?.id
        // The first step runs now, so a dropped piece settles from where it was let go.
        advance(move, step: firstStep)
        let laterSteps = (firstStep + 1)..<(move.points.count - 1)
        let turns = turnsBoard && !game.isOver
        guard !laterSteps.isEmpty || turns else { return }
        playback = Task {
            for step in laterSteps {
                try? await Task.sleep(for: .milliseconds(230))
                if Task.isCancelled { return }
                advance(move, step: step)
            }
            if turns {
                try? await Task.sleep(for: .milliseconds(450))
                if Task.isCancelled { return }
                animate { updateBottomSide() }
            }
            playback = nil
        }
    }

    private func advance(_ move: Move, step: Int) {
        let from = move.points[step]
        let to = move.points[step + 1]
        animate {
            if step == move.points.count - 2 {
                tracker.sync(to: game.position.layout, from: from, to: to)
            } else {
                tracker.move(from: from, to: to)
                tracker.remove(at: move.jumped[step])
            }
        }
    }

    private func stopPlayback() {
        playback?.cancel()
        playback = nil
    }

    private func updateBottomSide() {
        bottomSide = turnsBoard ? game.position.sideToMove : .first
    }

    private func animate(_ change: () -> Void) {
        withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : .snappy(duration: 0.28), change)
    }
}

extension GameSession: Hashable {
    nonisolated static func == (a: GameSession, b: GameSession) -> Bool { a === b }

    nonisolated func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}
