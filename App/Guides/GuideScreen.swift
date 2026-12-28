import GameCore
import SwiftUI

/// One guide: a board, a short explanation, and something to try.
struct GuideScreen<Position: CoachedPosition>: View {
    @State var session: GuideSession<Position>
    /// Nil after the last guide.
    let openNext: (() -> Void)?

    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        PracticeLayout(board: session.practice.board) {
            VStack(alignment: .leading, spacing: 12) {
                if let mistake = session.practice.mistake {
                    MistakeView(text: mistake) { session.tryAgain() }
                } else if session.phase == .finished {
                    finished
                } else {
                    step
                }
            }
        }
        .navigationTitle(session.guide.title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { session.practice.stop() }
    }

    @ViewBuilder
    private var step: some View {
        let count = session.guide.steps.count
        ProgressView(value: Double(session.index + (session.phase == .done ? 1 : 0)), total: Double(count))
            .tint(theme.accent)
            .accessibilityLabel("Step \(session.index + 1) of \(count)")
        if session.phase == .done, let task = session.step.task {
            PanelText(title: String(localized: "Good"), text: task.done, symbol: "checkmark.circle.fill")
        } else {
            PanelText(
                title: session.step.title, text: session.step.text,
                symbol: session.step.task == nil ? "book.fill" : "hand.tap.fill")
        }
        if session.missedSquare, session.phase == .asking, let task = session.step.task {
            Text("Not that square. \(task.hint)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        if session.canReveal {
            Button("Show me", systemImage: "lightbulb") { session.reveal() }
                .buttonStyle(.bordered)
        }
        if session.phase != .asking, !session.isReplying {
            Button("Continue") { session.advance() }
                .prominentButton()
                .controlSize(.large)
                .accessibilityIdentifier("next")
        }
    }

    @ViewBuilder
    private var finished: some View {
        PanelText(
            title: String(localized: "Lesson learned"), text: session.guide.finish, symbol: "checkmark.seal.fill")
        if let openNext {
            Button("Next lesson", systemImage: "arrow.right", action: openNext)
                .prominentButton()
                .controlSize(.large)
                .accessibilityIdentifier("next-guide")
        }
        HStack {
            Button("Start over") { session.startOver() }
            Button("Done") { dismiss() }
        }
        .buttonStyle(.bordered)
    }
}
