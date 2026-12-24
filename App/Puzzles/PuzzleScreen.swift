import GameCore
import SwiftUI

/// Solves one puzzle at a time, move by move.
@MainActor
@Observable
final class PuzzleSession<Position: CoachedPosition> {
    let puzzle: Puzzle
    let practice: Practice<Position>
    private(set) var isSolved = false
    private(set) var played = 0
    private(set) var comment = ""
    private(set) var hintsUsed = 0

    @ObservationIgnored private let start: Position
    @ObservationIgnored private let onSolve: () -> Void

    init(_ puzzle: Puzzle, onSolve: @escaping () -> Void) {
        self.puzzle = puzzle
        self.onSolve = onSolve
        // The puzzle files are checked by tests, so this cannot fail.
        start = try! Position(notation: puzzle.start)
        practice = Practice(start, lastMove: nil, bottomSide: start.sideToMove)
        practice.board.onMove = { [weak self] in self?.play($0) }
    }

    var prompt: String {
        let side = puzzle.game.name(of: start.sideToMove)
        return switch puzzle.goal {
        case .checkmate:
            puzzle.length == 1
                ? String(localized: "\(side) to move. Find checkmate in one move.")
                : String(localized: "\(side) to move. Force checkmate in \(puzzle.length) moves.")
        case .winPieces: String(localized: "\(side) to move. Find the move that comes out ahead.")
        case .winGame: String(localized: "\(side) to move. Win the game in \(puzzle.length) moves.")
        }
    }

    private var expected: Position.Move? {
        played < puzzle.line.count ? practice.board.legalMoves.first { $0.notation == puzzle.line[played] } : nil
    }

    /// First points out the piece, then the whole move.
    func hint() {
        guard let expected else { return }
        hintsUsed += 1
        if practice.board.spotlight == nil {
            practice.board.spotlight = expected.points[0]
        } else {
            practice.board.arrow = expected
        }
    }

    func startOver() {
        isSolved = false
        played = 0
        comment = ""
        practice.set(start, lastMove: nil, bottomSide: start.sideToMove)
    }

    private func play(_ move: Position.Move) {
        let puzzle = puzzle
        let played = played
        practice.attempt(move) { puzzle.verdict(on: move, in: $0, played: played) } accepted: { [weak self] text in
            self?.accepted(text)
        }
    }

    private func accepted(_ text: String) {
        played += 1
        withAnimation(.snappy) { comment = text }
        AccessibilityNotification.Announcement(text).post()
        // An unexpected checkmate also ends the puzzle, so look for a reply first.
        guard let reply = expected else {
            withAnimation(.snappy) { isSolved = true }
            onSolve()
            return
        }
        practice.reply(reply) { [weak self] in
            self?.played += 1
            self?.practice.board.isLocked = false
        }
    }
}

struct PuzzleScreen<Position: CoachedPosition>: View {
    @State var session: PuzzleSession<Position>
    let title: String
    /// Opens the next unsolved puzzle, or nil if there is none.
    let openNext: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        PracticeLayout(board: session.practice.board) {
            VStack(alignment: .leading, spacing: 12) {
                if let mistake = session.practice.mistake {
                    MistakeView(text: mistake) { session.practice.tryAgain() }
                } else if session.isSolved {
                    PanelText(title: String(localized: "Solved"), text: session.comment, symbol: "checkmark.seal.fill")
                    if let openNext {
                        Button("Next puzzle", action: openNext)
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                    } else {
                        Button("Done") { dismiss() }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                    }
                    Button("Start over") { session.startOver() }
                        .buttonStyle(.bordered)
                } else {
                    PanelText(
                        title: String(localized: "Your move"),
                        text: session.comment.isEmpty ? session.prompt : session.comment,
                        symbol: "puzzlepiece.fill")
                    Button("Hint", systemImage: "lightbulb") { session.hint() }
                        .buttonStyle(.bordered)
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { session.practice.stop() }
    }
}
