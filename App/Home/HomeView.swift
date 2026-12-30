import GameCore
import SwiftUI

/// The first screen: start or continue a game, learn, train, or solve puzzles.
struct HomeView: View {
    enum Route: Hashable {
        case chess(GameSession<ChessPosition>)
        case checkers(GameSession<CheckersPosition>)
        case guides
        case guide(Guide)
        case training
        case lesson(Lesson, TrainingView.Part)
        case puzzles
        /// Moves on within a chapter if one is given, or else through every puzzle.
        case puzzle(Puzzle, Chapter?)
        case campaign
    }

    let saves: SavedGames

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.theme) private var theme
    @Environment(\.featureAccess) private var access
    @Environment(AppSettings.self) private var settings
    @Environment(ProgressTracker.self) private var progress
    @Environment(CampaignTracker.self) private var campaign
    @State private var path: [Route] = []
    @State private var chess: [GameSlot: UnfinishedGame<ChessPosition>] = [:]
    @State private var checkers: [GameSlot: UnfinishedGame<CheckersPosition>] = [:]
    @State private var newGame: GameKind?
    @State private var isShowingSettings = false
    @State private var isShowingSkins = false

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text("Crownhead")
                            .font(.system(.largeTitle, design: theme.titleDesign).bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Group {
                            Button("Boards and pieces", systemImage: "paintpalette") { isShowingSkins = true }
                            Button("Settings", systemImage: "gearshape") { isShowingSettings = true }
                        }
                        .labelStyle(.iconOnly)
                        .font(.title2)
                        .frame(minWidth: 44, minHeight: 44)
                    }
                    grid {
                        card(chess) { path = [.chess($0)] }
                        card(checkers) { path = [.checkers($0)] }
                    }
                    if GameKind.allCases.contains(where: { access.isUnlocked(.campaign($0)) }) {
                        CampaignCard { path = [.campaign] }
                    }
                    grid(minimum: 260) {
                        LearnCard(
                            title: "How to play", detail: "The rules, one step at a time",
                            symbol: "book.fill", done: guidesDone, total: LearningLibrary.guides.count,
                            identifier: "open-guides"
                        ) { path = [.guides] }
                        LearnCard(
                            title: "Training ground", detail: "Pull off famous plays, stop them, and use them",
                            symbol: "graduationcap.fill", done: lessonsDone, total: LearningLibrary.lessons.count * 3,
                            identifier: "open-training"
                        ) { path = [.training] }
                        LearnCard(
                            title: "Puzzles", detail: "Find the best move",
                            symbol: "puzzlepiece.fill", done: puzzlesDone, total: LearningLibrary.puzzles.count,
                            identifier: "open-puzzles"
                        ) { path = [.puzzles] }
                    }
                }
                .padding(20)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
            .background(theme.background)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                destination(route)
                    .environment(\.goHome, { path = [] })
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) { HomeButton { path = [] } }
                    }
            }
        }
        .tint(theme.tint)
        .onAppear(perform: refresh)
        .onChange(of: path) { refresh() }
        .sheet(isPresented: $isShowingSettings) { SettingsView() }
        .sheet(isPresented: $isShowingSkins) { SkinsSheet() }
        .sheet(item: $newGame) { kind in
            NewGameSheet(kind: kind, inProgress: Set(kind == .chess ? Array(chess.keys) : Array(checkers.keys))) {
                start(kind, against: $0.opponent)
            }
        }
    }

    // MARK: Destinations

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .chess(let session): GameScreen(session: session)
        case .checkers(let session): GameScreen(session: session)
        case .guides: GuidesView { path.append(.guide($0)) }
        case .guide(let guide):
            Group {
                switch guide.game {
                case .chess: guideScreen(guide, as: ChessPosition.self)
                case .checkers: guideScreen(guide, as: CheckersPosition.self)
                }
            }
            .id(route)
        case .training: TrainingView { path.append(.lesson($0, $1)) }
        case .lesson(let lesson, let part):
            Group {
                switch lesson.game {
                case .chess: lessonScreen(lesson, part, as: ChessPosition.self)
                case .checkers: lessonScreen(lesson, part, as: CheckersPosition.self)
                }
            }
            .id(route)
        case .puzzles: PuzzlesView { path.append(.puzzle($0, nil)) }
        case .campaign:
            CampaignView(saves: saves) { step in
                switch step {
                case .lesson(let lesson, let part): path.append(.lesson(lesson, part))
                case .puzzle(let puzzle, let chapter): path.append(.puzzle(puzzle, chapter))
                case .chess(let session): path.append(.chess(session))
                case .checkers(let session): path.append(.checkers(session))
                }
            }
        case .puzzle(let puzzle, let chapter):
            Group {
                switch puzzle.game {
                case .chess: puzzleScreen(puzzle, in: chapter, as: ChessPosition.self)
                case .checkers: puzzleScreen(puzzle, in: chapter, as: CheckersPosition.self)
                }
            }
            .id(route)
        }
    }

    private func guideScreen<Position: CoachedPosition>(_ guide: Guide, as _: Position.Type) -> some View {
        let all = LearningLibrary.guides(for: guide.game)
        let next = all.drop { $0 != guide }.dropFirst().first
        return GuideScreen<Position>(
            session: GuideSession(guide) { progress.finish(LearningProgress.key(guide)) },
            openNext: next.map { next in { path[path.count - 1] = .guide(next) } }
        )
    }

    @ViewBuilder
    private func lessonScreen<Position: CoachedPosition>(
        _ lesson: Lesson, _ part: TrainingView.Part, as _: Position.Type
    ) -> some View {
        switch part {
        case .learn:
            LearnScreen<Position>(session: LearnSession(lesson) {
                progress.finish(LearningProgress.key(learn: lesson))
            }) {
                path[path.count - 1] = .lesson(lesson, .stop)
            }
        case .stop:
            StopScreen<Position>(session: StopSession(lesson) {
                progress.finish(LearningProgress.key(stop: lesson))
            }) {
                path[path.count - 1] = .lesson(lesson, .use)
            }
        case .use:
            UseScreen<Position>(session: UseSession(lesson) {
                progress.finish(LearningProgress.key(use: lesson))
            })
        }
    }

    private func puzzleScreen<Position: CoachedPosition>(
        _ puzzle: Puzzle, in chapter: Chapter?, as _: Position.Type
    ) -> some View {
        let group = LearningLibrary.puzzles(for: puzzle.game, puzzle.difficulty)
        let number = (group.firstIndex(of: puzzle) ?? 0) + 1
        let all = chapter.map(Campaign.puzzles) ?? LearningLibrary.puzzles.filter { $0.game == puzzle.game }
        let index = all.firstIndex(of: puzzle) ?? 0
        let next = (all[(index + 1)...] + all[..<index]).first {
            !progress.contains(LearningProgress.key($0))
        }
        return PuzzleScreen<Position>(
            session: PuzzleSession(puzzle) { progress.finish(LearningProgress.key(puzzle)) },
            title: "\(puzzle.difficulty.title) \(number)",
            openNext: next.map { next in { path[path.count - 1] = .puzzle(next, chapter) } }
        )
    }

    // MARK: Cards

    private func grid<Content: View>(
        minimum: CGFloat = 300, @ViewBuilder content: () -> Content
    ) -> some View {
        let width = typeSize.isAccessibilitySize ? 500 : minimum
        return LazyVGrid(
            columns: [GridItem(.adaptive(minimum: width), spacing: 20, alignment: .top)], spacing: 20, content: content)
    }

    @ViewBuilder
    private func card<Position: CoachedPosition>(
        _ games: [GameSlot: UnfinishedGame<Position>], open: @escaping (GameSession<Position>) -> Void
    ) -> some View {
        let kind = Position.kind
        if access.isUnlocked(.twoPlayer(kind)) || access.isUnlocked(.computer(kind, .first)) {
            GameCard(
                kind: kind,
                unfinished: GameSlot.allCases.compactMap { slot in
                    games[slot].map { GameCard.Unfinished(slot: slot, moves: $0.game.moves.count, opponent: $0.opponent) }
                },
                resume: { slot in
                    guard let saved = games[slot] else { return }
                    open(GameSession(
                        saved.game, against: saved.opponent, ranked: saved.ranked, campaign: campaign,
                        saves: saves, settings: settings))
                },
                start: { newGame = kind }
            )
        }
    }

    private func start(_ kind: GameKind, against opponent: ComputerOpponent?) {
        switch kind {
        case .chess: path = [.chess(GameSession(against: opponent, saves: saves, settings: settings))]
        case .checkers: path = [.checkers(GameSession(against: opponent, saves: saves, settings: settings))]
        }
    }

    private var guidesDone: Int {
        LearningLibrary.guides.filter { progress.contains(LearningProgress.key($0)) }.count
    }

    private var lessonsDone: Int {
        LearningLibrary.lessons.reduce(0) { count, lesson in
            count + (progress.contains(LearningProgress.key(learn: lesson)) ? 1 : 0)
                + (progress.contains(LearningProgress.key(stop: lesson)) ? 1 : 0)
                + (progress.contains(LearningProgress.key(use: lesson)) ? 1 : 0)
        }
    }

    private var puzzlesDone: Int {
        LearningLibrary.puzzles.filter { progress.contains(LearningProgress.key($0)) }.count
    }

    private func refresh() {
        guard path.isEmpty else { return }
        chess = unfinished()
        checkers = unfinished()
    }

    private func unfinished<Position: GamePosition>() -> [GameSlot: UnfinishedGame<Position>] {
        var games: [GameSlot: UnfinishedGame<Position>] = [:]
        for slot in GameSlot.allCases { games[slot] = saves.unfinishedGame(slot, Position.self) }
        return games
    }
}

extension GameKind: @retroactive Identifiable {
    public var id: Self { self }
}
