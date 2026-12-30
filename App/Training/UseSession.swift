import GameCore
import SwiftUI

/// Tests judgment: does the play work in this new position? If it does, the
/// player plays it out against a computer that fights back.
@MainActor
@Observable
final class UseSession<Position: CoachedPosition> {
    enum Phase: Hashable {
        case judge, play, watch, chanceDone, finished
    }

    let lesson: Lesson
    let practice: Practice<Position>
    private(set) var phase = Phase.judge
    private(set) var index = 0
    /// Whether the player judged the current chance correctly.
    private(set) var wasRight = false
    private(set) var rightCount = 0
    /// The computer's last move, in words.
    private(set) var replyName: String?

    @ObservationIgnored private var contest: Contest<Position>?
    @ObservationIgnored private let onFinish: () -> Void

    init(_ lesson: Lesson, onFinish: @escaping () -> Void) {
        self.lesson = lesson
        self.onFinish = onFinish
        let position = Self.start(of: lesson.use.chances[0])
        practice = Practice(position, lastMove: nil, bottomSide: position.sideToMove)
        practice.board.onMove = { [weak self] in self?.play($0) }
        practice.board.isLocked = true
    }

    private static func start(of chance: Lesson.Chance) -> Position {
        // The lesson files are checked by tests, so this cannot fail.
        try! Position(notation: chance.start)
    }

    var chance: Lesson.Chance { lesson.use.chances[index] }
    var count: Int { lesson.use.chances.count }
    var turnsLeft: Int { contest?.turnsLeft ?? 0 }

    // MARK: Judging

    func judge(works: Bool) {
        guard phase == .judge else { return }
        wasRight = works == chance.works
        if wasRight { rightCount += 1 }
        if let win = chance.win {
            contest = Contest(win, from: practice.board.position)
            practice.board.isLocked = false
            withCalmAnimation(.snappy) { phase = .play }
            if !wasRight { AccessibilityNotification.Announcement(win.hint).post() }
        } else if let trap = chance.trap {
            withCalmAnimation(.snappy) { phase = .watch }
            show(trap.line[...])
        }
    }

    /// Plays the tempting line on the board, so the player sees what goes wrong.
    private func show(_ line: ArraySlice<String>) {
        let next = line.first.flatMap { text in practice.board.legalMoves.first { $0.notation == text } }
        guard let next else { return finishChance() }
        practice.reply(next) { [weak self] in self?.show(line.dropFirst()) }
    }

    // MARK: Playing it out

    private func play(_ move: Position.Move) {
        guard let contest else { return }
        practice.attempt(move) { contest.verdict(on: move, in: $0) } accepted: { [weak self] reply, _ in
            guard let self else { return }
            guard let reply else { return finishChance() }
            let name = practice.board.position.plainText(for: reply)
            practice.reply(reply) { [weak self] in
                guard let self else { return }
                self.contest?.countTurn()
                withCalmAnimation(.snappy) { self.replyName = name }
                practice.board.isLocked = false
            }
        }
    }

    /// Points out a winning move, for a player who is stuck.
    func reveal() {
        practice.board.arrow = contest?.winningMoves(in: practice.board.position).first
    }

    // MARK: Moving on

    /// What the current chance teaches.
    var note: String { chance.win?.note ?? chance.trap?.note ?? "" }

    private func finishChance() {
        practice.board.isLocked = true
        withCalmAnimation(.snappy) { phase = .chanceDone }
        AccessibilityNotification.Announcement(note).post()
    }

    func advance() {
        guard phase == .chanceDone else { return }
        if index + 1 < count {
            begin(index + 1)
        } else {
            withCalmAnimation(.snappy) { phase = .finished }
            onFinish()
        }
    }

    func startOver() {
        rightCount = 0
        begin(0)
    }

    private func begin(_ index: Int) {
        self.index = index
        contest = nil
        replyName = nil
        let position = Self.start(of: chance)
        practice.set(position, lastMove: nil, bottomSide: position.sideToMove)
        practice.board.isLocked = true
        phase = .judge
    }
}
