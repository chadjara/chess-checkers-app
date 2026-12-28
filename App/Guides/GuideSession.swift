import GameCore
import SwiftUI

/// Takes the learner through a guide: read, try it on the board, and move on.
@MainActor
@Observable
final class GuideSession<Position: CoachedPosition> {
    enum Phase: Hashable {
        /// Only something to read.
        case reading
        /// Waiting for a move or a tap.
        case asking
        /// The step's task is done.
        case done
        case finished
    }

    let guide: Guide
    let practice: Practice<Position>
    private(set) var phase = Phase.reading
    private(set) var index = 0
    /// Shown after tapping the wrong square.
    private(set) var missedSquare = false
    /// While the other side is answering.
    private(set) var isReplying = false

    @ObservationIgnored private let onFinish: () -> Void

    init(_ guide: Guide, onFinish: @escaping () -> Void) {
        self.guide = guide
        self.onFinish = onFinish
        practice = Practice(Self.start(of: guide.steps[0]) ?? .initial, lastMove: nil, bottomSide: .first)
        practice.board.onMove = { [weak self] in self?.play($0) }
        beginStep()
    }

    private static func start(of step: Guide.Step) -> Position? {
        // The guide files are checked by tests, so this cannot fail.
        step.start.map { try! Position(notation: $0) }
    }

    var step: Guide.Step { guide.steps[index] }

    /// Whether to offer the answer.
    var canReveal: Bool { phase == .asking && (missedSquare || practice.misses > 0) }

    // MARK: Moving through the steps

    func advance() {
        guard phase == .reading || phase == .done, !isReplying else { return }
        if index + 1 < guide.steps.count {
            index += 1
            beginStep()
            AccessibilityNotification.Announcement("\(step.title). \(step.text)").post()
        } else {
            practice.board.isLocked = true
            withCalmAnimation(.snappy) { phase = .finished }
            onFinish()
        }
    }

    func startOver() {
        index = 0
        beginStep()
    }

    private func beginStep() {
        missedSquare = false
        if let position = Self.start(of: step) {
            practice.set(position, lastMove: nil, bottomSide: .first)
        }
        let board = practice.board
        board.onTapSquare = step.task?.tap == nil ? nil : { [weak self] in self?.tapped($0) }
        board.isLocked = step.task == nil
        phase = step.task == nil ? .reading : .asking
        pointOutSquares()
    }

    private func pointOutSquares() {
        practice.board.spotlights = points(step.marks ?? [])
    }

    private func points(_ names: [String]) -> Set<BoardPoint> {
        Set(BoardPoint.all.filter { point in Position.name(of: point).map(names.contains) ?? false })
    }

    // MARK: Trying it

    private func tapped(_ point: BoardPoint) {
        guard let task = step.task, let name = Position.name(of: point) else { return }
        guard name == task.tap else {
            withCalmAnimation(.snappy) { missedSquare = true }
            AccessibilityNotification.Announcement(task.hint).post()
            return
        }
        practice.board.onTapSquare = nil
        practice.board.spotlights = [point]
        complete(task)
    }

    private func play(_ move: Position.Move) {
        guard let task = step.task else { return }
        practice.attempt(move) { task.verdict(on: move, in: $0) } accepted: { [weak self] _ in
            self?.complete(task)
        }
    }

    private func complete(_ task: Guide.Task) {
        practice.board.isLocked = true
        withCalmAnimation(.snappy) { phase = .done }
        AccessibilityNotification.Announcement(task.done).post()
        guard let reply = practice.board.legalMoves.first(where: { $0.notation == task.reply }) else { return }
        isReplying = true
        practice.reply(reply) { [weak self] in self?.isReplying = false }
    }

    func tryAgain() {
        practice.tryAgain()
        pointOutSquares()
    }

    /// Points out the answer, for a learner who is stuck.
    func reveal() {
        guard let task = step.task else { return }
        if let square = task.tap {
            practice.board.spotlights = points([square])
        } else {
            practice.board.arrow = practice.board.legalMoves.first { task.moves?.contains($0.notation) == true }
        }
    }
}
