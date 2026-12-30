import GameCore
import SwiftUI

/// What lessons and puzzles share: judging a move off the main thread, showing
/// what goes wrong, and letting the player try again.
@MainActor
@Observable
final class Practice<Position: CoachedPosition> {
    typealias Move = Position.Move

    let board: BoardModel<Position>
    /// Set after a wrong move, until the player tries again.
    private(set) var mistake: String?
    private(set) var isChecking = false
    /// Wrong tries at the current question.
    private(set) var misses = 0

    @ObservationIgnored private var work: Task<Void, Never>?

    init(_ position: Position, lastMove: Move?, bottomSide: Side) {
        board = BoardModel(position, lastMove: lastMove, bottomSide: bottomSide)
    }

    /// Plays a move, then calls `accepted` or explains what is wrong with it.
    func attempt(
        _ move: Move, judge: @escaping @Sendable (Position) -> Verdict<Move>,
        accepted: @escaping @MainActor (String) -> Void
    ) {
        attempt(move, judge: judge) { _, text in accepted(text) }
    }

    /// The same, but also passes on the other side's answer to a good move.
    func attempt(
        _ move: Move, judge: @escaping @Sendable (Position) -> Verdict<Move>,
        accepted: @escaping @MainActor (Move?, String) -> Void
    ) {
        let start = board.position
        let lastMove = board.lastMove
        board.play(move)
        board.isLocked = true
        isChecking = true
        work = Task {
            let verdict = await Task.detached(priority: .userInitiated) { judge(start) }.value
            guard !Task.isCancelled else { return }
            isChecking = false
            if verdict.isAccepted {
                misses = 0
                accepted(verdict.reply, verdict.explanation)
                return
            }
            misses += 1
            withCalmAnimation(.snappy) { mistake = verdict.explanation }
            retryPosition = (start, lastMove)
            AccessibilityNotification.Announcement(verdict.explanation).post()
            if let reply = verdict.reply {
                try? await Task.sleep(for: .milliseconds(900))
                guard !Task.isCancelled else { return }
                board.play(reply)
            }
        }
    }

    @ObservationIgnored private var retryPosition: (Position, Move?)?

    func tryAgain() {
        guard let (position, lastMove) = retryPosition else { return }
        stop()
        board.show(position, lastMove: lastMove)
        board.isLocked = false
    }

    /// Plays the other side's move after a pause, then calls `finished`.
    func reply(_ move: Move, finished: @escaping @MainActor () -> Void) {
        board.isLocked = true
        work = Task {
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            board.play(move)
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            finished()
        }
    }

    /// Moves on to another question.
    func set(_ position: Position, lastMove: Move?, bottomSide: Side) {
        stop()
        misses = 0
        board.show(position, lastMove: lastMove)
        board.turn(to: bottomSide)
        board.isLocked = false
    }

    func stop() {
        work?.cancel()
        work = nil
        isChecking = false
        retryPosition = nil
        withCalmAnimation(.snappy) { mistake = nil }
    }
}
