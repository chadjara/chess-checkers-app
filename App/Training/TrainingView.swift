import GameCore
import SwiftUI

/// The training ground: famous plays, each taught from both sides.
struct TrainingView: View {
    enum Part: Hashable { case learn, stop, use }

    let open: (Lesson, Part) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.featureAccess) private var access
    @Environment(ProgressTracker.self) private var progress
    @ScaledMetric(relativeTo: .body) private var symbolHeight = 22

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Learn to pull off a famous play, learn to stop it, then use it in positions you haven't seen.")
                    .foregroundStyle(.secondary)
                ForEach(GameKind.allCases, id: \.self) { kind in
                    VStack(alignment: .leading, spacing: 14) {
                        Text(kind.title)
                            .font(.system(.title2, design: theme.titleDesign).bold())
                            .accessibilityAddTraits(.isHeader)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16)], spacing: 16) {
                            ForEach(LearningLibrary.lessons(for: kind)) { lesson in
                                if access.isUnlocked(.lesson(lesson.id)) { card(lesson) }
                            }
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        .navigationTitle("Training ground")
    }

    private func card(_ lesson: Lesson) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title).font(.headline)
                Text(lesson.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            // Side by side, unless the text is very large.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
            layout { buttons(lesson) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(16)
        .background(theme.panel, in: .rect(cornerRadius: 16))
    }

    @ViewBuilder
    private func buttons(_ lesson: Lesson) -> some View {
        button("Pull it off", "play", lesson, .learn, isDone: progress.contains(LearningProgress.key(learn: lesson)))
        button("Stop it", "shield", lesson, .stop, isDone: progress.contains(LearningProgress.key(stop: lesson)))
        button("Use it", "bolt", lesson, .use, isDone: progress.contains(LearningProgress.key(use: lesson)))
    }

    private func button(
        _ title: LocalizedStringKey, _ symbol: String, _ lesson: Lesson, _ part: Part, isDone: Bool
    ) -> some View {
        Button {
            open(lesson, part)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: isDone ? "checkmark.circle.fill" : symbol)
                    .font(.body.weight(.semibold))
                    // The symbols differ in height, but the tiles must not.
                    .frame(height: symbolHeight)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .buttonStyle(TileButtonStyle())
        .accessibilityHint(Text(lesson.title))
        .accessibilityValue(isDone ? Text("Finished") : Text(verbatim: ""))
        .accessibilityIdentifier("\(part)-\(lesson.id)")
    }
}

/// A wide, softly tinted tile. Tiles in a row share the space evenly.
private struct TileButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(theme.tint)
            .padding(.horizontal, 6)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(theme.tint.opacity(configuration.isPressed ? 0.28 : 0.14), in: .rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
    }
}
