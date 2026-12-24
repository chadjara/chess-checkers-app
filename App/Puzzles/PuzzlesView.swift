import GameCore
import SwiftUI

/// Every puzzle, grouped by game and difficulty.
struct PuzzlesView: View {
    let open: (Puzzle) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.featureAccess) private var access
    @Environment(ProgressTracker.self) private var progress
    @AppStorage("puzzleGame") private var game = GameKind.chess
    @ScaledMetric(relativeTo: .headline) private var tile = 64

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Picker("Game", selection: $game) {
                    ForEach(GameKind.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                ForEach(Puzzle.Difficulty.allCases, id: \.self) { difficulty in
                    section(difficulty, LearningLibrary.puzzles(for: game, difficulty))
                }
            }
            .padding(20)
            .frame(maxWidth: 800)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        .navigationTitle("Puzzles")
    }

    private func section(_ difficulty: Puzzle.Difficulty, _ puzzles: [Puzzle]) -> some View {
        let solved = puzzles.filter { progress.contains(LearningProgress.key($0)) }.count
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(difficulty.title)
                    .font(.system(.title2, design: theme.titleDesign).bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(solved) of \(puzzles.count) solved")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: tile), spacing: 12)], spacing: 12) {
                ForEach(Array(puzzles.enumerated()), id: \.element.id) { index, puzzle in
                    if access.isUnlocked(.puzzle(puzzle.id)) {
                        button(puzzle, number: index + 1, isSolved: progress.contains(LearningProgress.key(puzzle)))
                    }
                }
            }
        }
    }

    private func button(_ puzzle: Puzzle, number: Int, isSolved: Bool) -> some View {
        Button {
            open(puzzle)
        } label: {
            VStack(spacing: 2) {
                Text("\(number)")
                    .font(.system(.title3, design: theme.titleDesign).bold())
                Image(systemName: isSolved ? "checkmark.circle.fill" : "circle")
                    .font(.footnote)
                    .foregroundStyle(isSolved ? AnyShapeStyle(theme.accent) : AnyShapeStyle(.tertiary))
            }
            .frame(maxWidth: .infinity, minHeight: tile)
            .background(theme.panel, in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Puzzle \(number)")
        .accessibilityValue(isSolved ? Text("Solved") : Text("Not solved"))
        .accessibilityIdentifier("puzzle-\(puzzle.id)")
    }
}
