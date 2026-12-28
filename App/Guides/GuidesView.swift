import GameCore
import SwiftUI

/// How to play: the rules of each game, then forks and simple endgames.
struct GuidesView: View {
    let open: (Guide) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.featureAccess) private var access
    @Environment(ProgressTracker.self) private var progress
    @State private var game = GameKind.chess

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("New here? Start at the top. Each lesson takes a minute or two, and you try everything on the board.")
                    .foregroundStyle(.secondary)
                Picker("Game", selection: $game) {
                    ForEach(GameKind.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                ForEach(Guide.Topic.allCases, id: \.self) { topic in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(title(of: topic))
                            .font(.system(.title2, design: theme.titleDesign).bold())
                            .accessibilityAddTraits(.isHeader)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                            ForEach(guides(topic)) { row($0) }
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        .navigationTitle("How to play")
    }

    private func guides(_ topic: Guide.Topic) -> [Guide] {
        LearningLibrary.guides(for: game).filter { $0.topic == topic && access.isUnlocked(.guide($0.id)) }
    }

    private func title(of topic: Guide.Topic) -> LocalizedStringKey {
        switch topic {
        case .rules: "The rules"
        case .forks: "Forks"
        case .endgames: "Simple endgames"
        }
    }

    private func row(_ guide: Guide) -> some View {
        let isDone = progress.contains(LearningProgress.key(guide))
        return Button {
            open(guide)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "play.circle")
                    .font(.title2)
                    .foregroundStyle(theme.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(guide.title).font(.headline)
                    Text(guide.summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(theme.panel, in: .rect(cornerRadius: 16))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(isDone ? Text("Finished") : Text(verbatim: ""))
        .accessibilityIdentifier("guide-\(guide.id)")
    }
}
