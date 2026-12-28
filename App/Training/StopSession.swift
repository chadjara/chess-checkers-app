import GameCore
import SwiftUI

/// Plays the defending side of a lesson: spot the threat, then stop it.
@MainActor
@Observable
final class StopSession<Position: CoachedPosition> {
    enum Phase: Hashable {
        case spot, answer, stageDone, finished
    }

    let lesson: Lesson
    let practice: Practice<Position>
    private(set) var phase = Phase.spot
    private(set) var stageIndex = 0
    /// Why the accepted move works.
    private(set) var praise = ""
    /// Shown after tapping the wrong square.
    private(set) var missedSquare = false

    @ObservationIgnored private let onFinish: () -> Void

    init(_ lesson: Lesson, onFinish: @escaping () -> Void) {
        self.lesson = lesson
        self.onFinish = onFinish
        let (position, lastMove) = Self.start(of: lesson.stop.stages[0])
        practice = Practice(position, lastMove: lastMove, bottomSide: position.sideToMove)
        practice.board.onMove = { [weak self] in self?.play($0) }
        askForThreat()
    }

    private static func start(of stage: Lesson.Stage) -> (Position, Position.Move?) {
        // The lesson files are checked by tests, so this cannot fail.
        var game = Game(start: stage.start.map { try! Position(notation: $0) } ?? Position.initial)
        for move in stage.lead { try! game.play(Position.Move(notation: move)!) }
        return (game.position, game.moves.last)
    }

    var stage: Lesson.Stage { lesson.stop.stages[stageIndex] }

    private var threatSquare: BoardPoint? {
        BoardPoint.all.first { Position.name(of: $0) == stage.threat.square }
    }

    private func askForThreat() {
        phase = .spot
        missedSquare = false
        practice.board.onTapSquare = { [weak self] in self?.tapped($0) }
    }

    private func tapped(_ point: BoardPoint) {
        if point == threatSquare {
            found()
        } else {
            withCalmAnimation(.snappy) { missedSquare = true }
        }
    }

    /// Points out the square, for a player who is stuck.
    func showThreat() { found() }

    private func found() {
        practice.board.onTapSquare = nil
        practice.board.spotlights = Set([threatSquare].compactMap(\.self))
        withCalmAnimation(.snappy) { phase = .answer }
        AccessibilityNotification.Announcement(stage.threat.note).post()
    }

    /// Points out a move that works, for a player who is stuck.
    func reveal() {
        practice.board.arrow = practice.board.legalMoves.first { stage.answers[$0.notation] != nil }
    }

    private func play(_ move: Position.Move) {
        let stage = stage
        practice.attempt(move) { stage.verdict(on: move, in: $0) } accepted: { [weak self] text in
            guard let self else { return }
            withCalmAnimation(.snappy) {
                self.praise = text
                self.phase = .stageDone
            }
            AccessibilityNotification.Announcement(text).post()
        }
    }

    func advance() {
        guard phase == .stageDone else { return }
        if stageIndex + 1 < lesson.stop.stages.count {
            begin(stageIndex + 1)
        } else {
            withCalmAnimation(.snappy) { phase = .finished }
            onFinish()
        }
    }

    func startOver() { begin(0) }

    private func begin(_ index: Int) {
        stageIndex = index
        let (position, lastMove) = Self.start(of: stage)
        practice.set(position, lastMove: lastMove, bottomSide: position.sideToMove)
        askForThreat()
    }
}

extension BoardPoint {
    static let all = (0..<64).map { BoardPoint(file: $0 % 8, rank: $0 / 8) }
}
