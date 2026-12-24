import GameCore
import SwiftUI

/// Plays the winning side of a lesson: first with each move explained, then
/// again from memory.
@MainActor
@Observable
final class LearnSession<Position: CoachedPosition> {
    enum Phase: Hashable {
        case guided, solo, finished
        /// A round is complete and the next one is waiting.
        case roundDone
    }

    let lesson: Lesson
    let practice: Practice<Position>
    private(set) var phase = Phase.guided
    private(set) var isSolo = false
    private(set) var round = 0
    private(set) var step = 0

    @ObservationIgnored private let onFinish: () -> Void

    init(_ lesson: Lesson, onFinish: @escaping () -> Void) {
        self.lesson = lesson
        self.onFinish = onFinish
        practice = Practice(
            Self.start(of: lesson.learn.rounds[0]), lastMove: nil, bottomSide: lesson.learn.side)
        practice.board.onMove = { [weak self] in self?.play($0) }
        next()
    }

    private static func start(of round: Lesson.Round) -> Position {
        // The lesson files are checked by tests, so this cannot fail.
        round.start.map { try! Position(notation: $0) } ?? .initial
    }

    private var steps: [Lesson.Step] { lesson.learn.rounds[round].steps }
    private var isOver: Bool { step >= steps.count }

    private var expected: Position.Move? {
        isOver ? nil : practice.board.legalMoves.first { $0.notation == steps[step].move }
    }

    // MARK: What the panel shows

    /// The other side's last move, in words.
    private(set) var replyName = ""

    /// The other side's last move and what it does.
    var replyText: String? {
        guard !isSolo, step > 0, !isPlayersStep(step - 1) else { return nil }
        return steps[step - 1].note
    }

    /// The player's own last move, shown while the other side thinks.
    var playedText: String? {
        step > 0 && isPlayersStep(step - 1) ? steps[step - 1].note : nil
    }

    /// The move to play now, or the one that just finished the round.
    var instruction: String? {
        if phase == .roundDone || phase == .finished { return steps.last?.note }
        return isSolo || isOver ? nil : steps[step].note
    }

    var moveName: String? {
        guard !isSolo, let expected else { return nil }
        return practice.board.position.plainText(for: expected)
    }

    func isPlayersStep(_ index: Int) -> Bool {
        let first = Self.start(of: lesson.learn.rounds[round]).sideToMove
        return (index.isMultiple(of: 2) ? first : first.opponent) == lesson.learn.side
    }

    // MARK: Playing

    /// Shows the arrow for the current move while playing from memory.
    func reveal() {
        practice.board.arrow = expected
    }

    func tryAgain() {
        practice.tryAgain()
        if !isSolo { practice.board.arrow = expected }
    }

    /// Starts the next round, the replay from memory, or nothing if done.
    func advance() {
        guard phase == .roundDone else { return }
        if round + 1 < lesson.learn.rounds.count {
            begin(round: round + 1)
        } else {
            isSolo = true
            begin(round: 0)
        }
    }

    func startOver() {
        isSolo = false
        begin(round: 0)
    }

    private func begin(round: Int) {
        self.round = round
        step = 0
        phase = isSolo ? .solo : .guided
        practice.set(Self.start(of: lesson.learn.rounds[round]), lastMove: nil, bottomSide: lesson.learn.side)
        next()
    }

    private func next() {
        guard !isOver else {
            practice.board.isLocked = true
            if isSolo, round + 1 == lesson.learn.rounds.count {
                phase = .finished
                onFinish()
            } else if isSolo {
                begin(round: round + 1)
            } else {
                phase = .roundDone
            }
            return
        }
        guard let expected else { return assertionFailure("Illegal lesson move") }
        if isPlayersStep(step) {
            practice.board.isLocked = false
            if !isSolo { practice.board.arrow = expected }
        } else {
            replyName = practice.board.position.plainText(for: expected)
            practice.reply(expected) { [weak self] in
                self?.step += 1
                self?.next()
            }
        }
    }

    private func play(_ move: Position.Move) {
        guard let expected else { return }
        let name = practice.board.position.plainText(for: expected)
        let isRight = move == expected
        let shouldName = !isSolo
        practice.attempt(move) { position in
            if isRight { return Verdict(isAccepted: true, explanation: "", reply: nil) }
            if let drawback = position.drawback(of: move) {
                return Verdict(isAccepted: false, explanation: drawback.explanation, reply: drawback.reply)
            }
            let text = shouldName
                ? "That move is legal, but here the lesson plays: \(name)."
                : "That move is legal, but it isn't part of this plan."
            return Verdict(isAccepted: false, explanation: text, reply: nil)
        } accepted: { [weak self] _ in
            self?.step += 1
            self?.next()
        }
    }
}
