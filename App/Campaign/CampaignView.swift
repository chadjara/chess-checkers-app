import GameCore
import SwiftUI

/// The campaign: a rating, ranks, and chapters that open one after another.
struct CampaignView: View {
    enum Step {
        case lesson(Lesson, TrainingView.Part)
        case puzzle(Puzzle, Chapter)
        case chess(GameSession<ChessPosition>)
        case checkers(GameSession<CheckersPosition>)
    }

    let saves: SavedGames
    let open: (Step) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.featureAccess) private var access
    @Environment(AppSettings.self) private var settings
    @Environment(ProgressTracker.self) private var progress
    @Environment(CampaignTracker.self) private var campaign
    @AppStorage("campaignGame") private var kind = GameKind.chess
    @State private var chess: UnfinishedGame<ChessPosition>?
    @State private var checkers: UnfinishedGame<CheckersPosition>?

    private var record: RankedRecord { campaign[kind] }
    /// The ranked game in progress, which has to end before another starts.
    private var current: (match: RankedMatch, level: Difficulty)? {
        let (ranked, opponent) = kind == .chess
            ? (chess?.ranked, chess?.opponent) : (checkers?.ranked, checkers?.opponent)
        guard let ranked, let opponent else { return nil }
        return (ranked, opponent.level)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Picker("Game", selection: $kind) {
                    ForEach(GameKind.allCases.filter { access.isUnlocked(.campaign($0)) }, id: \.self) {
                        Text($0.title).tag($0)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                StandingView(kind: kind, record: record)
                rankedCard
                ForEach(Array(Campaign.chapters(for: kind).enumerated()), id: \.element.id) { index, chapter in
                    ChapterCard(
                        chapter: chapter, number: index + 1,
                        state: state(of: chapter), record: record,
                        gameButton: gameButton(for: chapter),
                        openLesson: { open(.lesson($0, $1)) },
                        openPuzzle: { open(.puzzle($0, chapter)) },
                        openGame: {
                            if current == nil {
                                start(ComputerOpponent(level: chapter.level, side: chapter.side.opponent), chapter: chapter)
                            } else {
                                resume()
                            }
                        }
                    )
                }
            }
            .padding(20)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        .navigationTitle("Campaign")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: refresh)
    }

    // MARK: Ranked games

    private var rankedCard: some View {
        let level = Rating.fairLevel(for: record.rating)
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(current == nil ? "Ranked game" : "Ranked game in progress")
                    .font(.headline)
                Text("""
                    \(current == nil ? "Your best match" : "You are playing"): \
                    \((current?.level ?? level).title), rated \((current?.level ?? level).rating). \
                    No hints or undo.
                    """)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Button {
                if current == nil {
                    start(ComputerOpponent(level: level, side: record.nextSide.opponent), chapter: nil)
                } else {
                    resume()
                }
            } label: {
                Text(current == nil ? "Play ranked game" : "Continue ranked game").frame(maxWidth: .infinity)
            }
            .prominentButton()
            .controlSize(.large)
            .accessibilityIdentifier("play-ranked")
        }
        .padding(18)
        .background(theme.panel, in: .rect(cornerRadius: 20))
    }

    private func gameButton(for chapter: Chapter) -> ChapterCard.GameButton {
        guard let current else { return .play }
        return current.match.chapter == chapter.id ? .resume : .blocked
    }

    private func start(_ opponent: ComputerOpponent, chapter: Chapter?) {
        let match = RankedMatch(chapter: chapter?.id)
        switch kind {
        case .chess:
            open(.chess(GameSession(
                against: opponent, ranked: match, campaign: campaign, saves: saves, settings: settings)))
        case .checkers:
            open(.checkers(GameSession(
                against: opponent, ranked: match, campaign: campaign, saves: saves, settings: settings)))
        }
    }

    private func resume() {
        switch kind {
        case .chess:
            guard let chess else { return }
            open(.chess(session(for: chess)))
        case .checkers:
            guard let checkers else { return }
            open(.checkers(session(for: checkers)))
        }
    }

    private func session<Position: CoachedPosition>(for saved: UnfinishedGame<Position>) -> GameSession<Position> {
        GameSession(
            saved.game, against: saved.opponent, ranked: saved.ranked, campaign: campaign,
            saves: saves, settings: settings)
    }

    // MARK: Chapters

    private func state(of chapter: Chapter) -> ChapterCard.Status {
        if Campaign.isComplete(chapter, progress.progress, record) { return .complete }
        return Campaign.isOpen(chapter, progress.progress, record) ? .open : .locked
    }

    private func refresh() {
        chess = saves.unfinishedGame(.ranked, ChessPosition.self)
        checkers = saves.unfinishedGame(.ranked, CheckersPosition.self)
    }
}

/// One chapter and the steps in it.
struct ChapterCard: View {
    enum Status { case locked, open, complete }
    enum GameButton { case play, resume, blocked }

    let chapter: Chapter
    let number: Int
    let state: Status
    let record: RankedRecord
    let gameButton: GameButton
    let openLesson: (Lesson, TrainingView.Part) -> Void
    let openPuzzle: (Puzzle) -> Void
    let openGame: () -> Void

    @Environment(\.theme) private var theme
    @Environment(ProgressTracker.self) private var progress

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Chapter \(number)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(state == .locked ? AnyShapeStyle(.secondary) : AnyShapeStyle(theme.accent))
                    Text(chapter.title)
                        .font(.system(.title3, design: theme.titleDesign).bold())
                    Text(state == .locked ? "Finish chapter \(number - 1) to open this." : LocalizedStringKey(chapter.intro))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if state != .open {
                    Image(systemName: state == .complete ? "checkmark.seal.fill" : "lock.fill")
                        .font(.title2)
                        .foregroundStyle(state == .complete ? AnyShapeStyle(theme.accent) : AnyShapeStyle(.secondary))
                        .accessibilityLabel(state == .complete ? "Complete" : "Locked")
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(chapter.id)
            if state != .locked { steps }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(theme.panel, in: .rect(cornerRadius: 20))
    }

    @ViewBuilder
    private var steps: some View {
        VStack(spacing: 0) {
            if let lesson = Campaign.lesson(of: chapter) {
                row(
                    "Pull it off: \(lesson.title)", symbol: "graduationcap", identifier: "learn",
                    isDone: progress.contains(LearningProgress.key(learn: lesson))
                ) { openLesson(lesson, .learn) }
                row(
                    "Stop it: \(lesson.title)", symbol: "shield", identifier: "stop",
                    isDone: progress.contains(LearningProgress.key(stop: lesson))
                ) { openLesson(lesson, .stop) }
            }
            let puzzles = Campaign.puzzles(of: chapter)
            let unsolved = puzzles.filter { !progress.contains(LearningProgress.key($0)) }
            row(
                "Puzzles: \(puzzles.count - unsolved.count) of \(puzzles.count) solved", symbol: "puzzlepiece",
                identifier: "puzzles", isDone: unsolved.isEmpty
            ) {
                if let puzzle = unsolved.first ?? puzzles.first { openPuzzle(puzzle) }
            }
            row(gameTitle, symbol: "trophy", identifier: "game", isDone: record.passed.contains(chapter.id)) {
                openGame()
            }
            .disabled(gameButton == .blocked)
        }
    }

    private var gameTitle: LocalizedStringKey {
        switch gameButton {
        case .play: "Win or draw against \(chapter.level.title), rated \(chapter.level.rating)"
        case .resume: "Continue your game against \(chapter.level.title)"
        case .blocked: "Finish your other ranked game first"
        }
    }

    private func row(
        _ title: LocalizedStringKey, symbol: String, identifier: String, isDone: Bool, action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 0) {
            Divider()
            Button(action: action) {
                HStack(spacing: 12) {
                    Image(systemName: isDone ? "checkmark.circle.fill" : symbol)
                        .foregroundStyle(isDone ? theme.accent : theme.tint)
                        .frame(minWidth: 28)
                        .accessibilityHidden(true)
                    Text(title).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 12)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isDone ? Text("Finished") : Text(verbatim: ""))
            .accessibilityIdentifier("\(chapter.id)-\(identifier)")
        }
    }
}
