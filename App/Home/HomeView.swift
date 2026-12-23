import GameCore
import SwiftUI

/// The first screen: pick a game, and start or continue it.
struct HomeView: View {
    enum Route: Hashable {
        case chess(GameSession<ChessPosition>)
        case checkers(GameSession<CheckersPosition>)
    }

    let saves: SavedGames

    @Environment(\.theme) private var theme
    @Environment(\.featureAccess) private var access
    @State private var path: [Route] = []
    @State private var chess: Game<ChessPosition>?
    @State private var checkers: Game<CheckersPosition>?

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Crownhead")
                        .font(.system(.largeTitle, design: theme.titleDesign).bold())
                        .accessibilityAddTraits(.isHeader)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 20)], spacing: 20) {
                        if access.isUnlocked(.twoPlayer(.chess)) {
                            card(chess) { path = [.chess(GameSession($0, saves: saves))] }
                        }
                        if access.isUnlocked(.twoPlayer(.checkers)) {
                            card(checkers) { path = [.checkers(GameSession($0, saves: saves))] }
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
            .background(theme.background)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .chess(let session): GameScreen(session: session)
                case .checkers(let session): GameScreen(session: session)
                }
            }
        }
        .tint(theme.tint)
        .onAppear(perform: refresh)
        .onChange(of: path) { refresh() }
    }

    private func card<Position: GamePosition>(
        _ unfinished: Game<Position>?, open: @escaping (Game<Position>) -> Void
    ) -> some View {
        GameCard(kind: Position.kind, unfinishedMoves: unfinished?.moves.count) {
            if let unfinished { open(unfinished) }
        } start: {
            open(Game())
        }
    }

    private func refresh() {
        chess = saves.unfinishedGame(ChessPosition.self)
        checkers = saves.unfinishedGame(CheckersPosition.self)
    }
}

/// One game on the home screen.
struct GameCard: View {
    let kind: GameKind
    /// How many moves the game in progress has, or nil if there is none.
    let unfinishedMoves: Int?
    let resume: () -> Void
    let start: () -> Void

    @Environment(\.theme) private var theme
    @State private var isConfirming = false

    private var shapes: [PieceShape] {
        kind == .chess ? [.knight, .queen, .king, .rook] : [.checker, .crownedChecker, .checker, .crownedChecker]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            banner
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.title)
                        .font(.system(.title, design: theme.titleDesign).bold())
                        .accessibilityAddTraits(.isHeader)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 12) {
                    if unfinishedMoves != nil {
                        Button("Continue", action: resume)
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("continue-\(kind.rawValue)")
                        newGame.buttonStyle(.bordered)
                    } else {
                        newGame.buttonStyle(.borderedProminent)
                    }
                }
                .controlSize(.large)
            }
            .padding(18)
        }
        .background(theme.panel, in: .rect(cornerRadius: 20))
        .clipShape(.rect(cornerRadius: 20))
        .confirmationDialog(
            "Replace the game in progress?", isPresented: $isConfirming, titleVisibility: .visible
        ) {
            Button("Start a new game", role: .destructive, action: start)
        }
    }

    private var detail: String {
        guard let unfinishedMoves else { return String(localized: "Two players, one device") }
        return String(localized: "In progress, moves played: \(unfinishedMoves)")
    }

    private var newGame: some View {
        Button("New game") {
            if unfinishedMoves == nil { start() } else { isConfirming = true }
        }
        .accessibilityIdentifier("new-\(kind.rawValue)")
    }

    /// A slice of the board with a few pieces on it.
    private var banner: some View {
        HStack(spacing: 0) {
            ForEach(Array(shapes.enumerated()), id: \.offset) { index, shape in
                let isDark = kind == .checkers || index.isMultiple(of: 2)
                ZStack {
                    Rectangle().fill(isDark ? theme.board.darkSquare : theme.board.lightSquare)
                    PieceView(piece: BoardPiece(shape: shape, side: index < 2 ? .first : .second))
                        .padding(8)
                }
                .aspectRatio(1, contentMode: .fit)
            }
        }
        .accessibilityHidden(true)
    }
}
