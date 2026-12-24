import GameCore
import SwiftUI

/// The winning side of a famous play.
struct LearnScreen<Position: CoachedPosition>: View {
    @State var session: LearnSession<Position>
    let openStop: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        PracticeLayout(board: session.practice.board) {
            VStack(alignment: .leading, spacing: 12) {
                if let mistake = session.practice.mistake {
                    MistakeView(text: mistake) { session.tryAgain() }
                } else {
                    content
                }
            }
        }
        .navigationTitle(session.lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { session.practice.stop() }
    }

    @ViewBuilder
    private var content: some View {
        switch session.phase {
        case .guided:
            if session.round == 0, session.step <= 1 {
                Text(session.lesson.learn.intro).font(.body)
            }
            if let reply = session.replyText {
                PanelText(title: opponentTitle, text: reply)
            }
            if session.isPlayersStep(session.step), let text = session.instruction, let move = session.moveName {
                PanelText(title: String(localized: "Play \(move)"), text: text, symbol: "arrow.right.circle.fill")
            } else if let text = session.playedText {
                PanelText(title: String(localized: "Good"), text: text, symbol: "checkmark.circle.fill")
            }
        case .solo:
            PanelText(
                title: String(localized: "Now from memory"),
                text: String(localized: "Play the same moves again without help."),
                symbol: "brain.head.profile")
            Button("Show me", systemImage: "lightbulb") { session.reveal() }
                .buttonStyle(.bordered)
        case .roundDone:
            if let text = session.instruction {
                PanelText(title: String(localized: "That's it"), text: text, symbol: "checkmark.circle.fill")
            }
            if isLastRound { Text(session.lesson.learn.finish).font(.body) }
            Button(isLastRound ? "Play it from memory" : "Next example") { session.advance() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("next")
        case .finished:
            PanelText(
                title: String(localized: "Lesson learned"), text: session.lesson.learn.finish,
                symbol: "checkmark.seal.fill")
            Button("Now learn to stop it", systemImage: "shield", action: openStop)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("open-stop")
            HStack {
                Button("Start over") { session.startOver() }
                Button("Done") { dismiss() }
            }
            .buttonStyle(.bordered)
        }
    }

    private var isLastRound: Bool { session.round == session.lesson.learn.rounds.count - 1 }

    private var opponentTitle: String {
        let name = session.lesson.game.name(of: session.lesson.learn.side.opponent)
        let text = session.practice.board.lastMove.map { session.lesson.game.text(for: $0) } ?? ""
        return String(localized: "\(name) plays \(text)")
    }
}

/// The defending side of a famous play.
struct StopScreen<Position: CoachedPosition>: View {
    @State var session: StopSession<Position>

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        PracticeLayout(board: session.practice.board) {
            VStack(alignment: .leading, spacing: 12) {
                if let mistake = session.practice.mistake {
                    MistakeView(text: mistake) { session.practice.tryAgain() }
                } else {
                    content
                }
            }
        }
        .navigationTitle("Stop it: \(session.lesson.title)")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { session.practice.stop() }
    }

    @ViewBuilder
    private var content: some View {
        switch session.phase {
        case .spot:
            if session.stageIndex == 0 { Text(session.lesson.stop.intro).font(.body) }
            PanelText(
                title: String(localized: "Spot the threat"), text: session.stage.threat.question,
                symbol: "eye.fill")
            if session.missedSquare {
                Text("Not that square. Look again.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Show me", systemImage: "lightbulb") { session.showThreat() }
                    .buttonStyle(.bordered)
            }
        case .answer:
            PanelText(
                title: String(localized: "The threat"), text: session.stage.threat.note,
                symbol: "exclamationmark.triangle.fill", isWarning: true)
            PanelText(title: String(localized: "Your move"), text: session.stage.task, symbol: "shield.fill")
            if session.practice.misses > 0 {
                Button("Show me", systemImage: "lightbulb") { session.reveal() }
                    .buttonStyle(.bordered)
            }
        case .stageDone:
            PanelText(title: String(localized: "Defended"), text: session.praise, symbol: "checkmark.circle.fill")
            Button("Continue") { session.advance() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("next")
        case .finished:
            PanelText(
                title: String(localized: "Lesson learned"), text: session.lesson.stop.finish,
                symbol: "checkmark.seal.fill")
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Button("Start over") { session.startOver() }
                .buttonStyle(.bordered)
        }
    }
}

extension GameKind {
    /// Names a move by its squares, such as "e2 to e4".
    func text(for move: some GameMove) -> String {
        let names = [move.points.first, move.points.last].compactMap { point in
            point.flatMap { self == .chess ? ChessPosition.name(of: $0) : CheckersPosition.name(of: $0) }
        }
        return names.count == 2 ? String(localized: "\(names[0]) to \(names[1])") : ""
    }
}
