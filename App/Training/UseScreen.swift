import GameCore
import SwiftUI

/// New positions for a famous play: decide whether it works, then prove it.
struct UseScreen<Position: CoachedPosition>: View {
    @State var session: UseSession<Position>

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
        .navigationTitle("Use it: \(session.lesson.title)")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { session.practice.stop() }
    }

    @ViewBuilder
    private var content: some View {
        switch session.phase {
        case .judge:
            if session.index == 0 { Text(session.lesson.use.intro).font(.body) }
            PanelText(
                title: String(localized: "Position \(session.index + 1) of \(session.count)"),
                text: session.chance.question, symbol: "questionmark.circle.fill")
            ViewThatFits(in: .horizontal) {
                HStack { choices }
                VStack(alignment: .leading) { choices }
            }
        case .play:
            if let name = session.replyName {
                PanelText(
                    title: String(localized: "The computer played: \(name)"), text: goal, symbol: "arrow.uturn.forward")
            } else if session.wasRight {
                PanelText(title: String(localized: "Right, it works"), text: goal, symbol: "checkmark.circle.fill")
            } else if let win = session.chance.win {
                PanelText(
                    title: String(localized: "Look again"), text: "\(win.hint) \(goal)", symbol: "eye.fill",
                    isWarning: true)
            }
            if session.practice.misses > 0 || !session.wasRight {
                Button("Show me", systemImage: "lightbulb") { session.reveal() }
                    .buttonStyle(.bordered)
            }
        case .watch:
            PanelText(
                title: session.wasRight ? String(localized: "Right, it fails") : String(localized: "It looks good, but"),
                text: String(localized: "Watch what would happen."), symbol: "eye.fill", isWarning: !session.wasRight)
        case .chanceDone:
            PanelText(
                title: session.chance.works ? String(localized: "You did it") : String(localized: "Why it fails"),
                text: session.note,
                symbol: session.chance.works ? "checkmark.circle.fill" : "exclamationmark.triangle.fill",
                isWarning: !session.chance.works)
            Button("Continue") { session.advance() }
                .prominentButton()
                .controlSize(.large)
                .accessibilityIdentifier("next")
        case .finished:
            PanelText(
                title: String(localized: "You judged \(session.rightCount) of \(session.count) correctly"),
                text: session.lesson.use.finish, symbol: "checkmark.seal.fill")
            Button("Done") { dismiss() }
                .prominentButton()
                .controlSize(.large)
            Button("Start over") { session.startOver() }
                .buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    private var choices: some View {
        Button("Yes, go for it", systemImage: "bolt.fill") { session.judge(works: true) }
            .prominentButton()
            .controlSize(.large)
            .accessibilityIdentifier("use-yes")
        Button("No, it fails", systemImage: "hand.raised.fill") { session.judge(works: false) }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .accessibilityIdentifier("use-no")
    }

    /// What is left to do, in words.
    private var goal: String {
        guard let win = session.chance.win else { return "" }
        let turns = session.turnsLeft
        return switch win.result {
        case .checkmate:
            turns == 1
                ? String(localized: "Give checkmate now.") : String(localized: "Give checkmate within \(turns) moves.")
        case .winsPieces:
            turns == 1
                ? String(localized: "Finish it now and come out ahead.")
                : String(localized: "Come out ahead within \(turns) moves.")
        case .crowned:
            turns == 1
                ? String(localized: "Get your king now.") : String(localized: "Get a king within \(turns) moves.")
        case .winsGame:
            turns == 1
                ? String(localized: "Win the game now.") : String(localized: "Win the game within \(turns) moves.")
        }
    }
}
