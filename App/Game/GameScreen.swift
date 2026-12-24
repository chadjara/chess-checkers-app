import GameCore
import SwiftUI

/// A two-player game: the board, both players, the moves, and the controls.
struct GameScreen<Position: GamePosition>: View {
    @Bindable var session: GameSession<Position>

    private enum Confirmation: String, Identifiable {
        case resign, restart
        var id: String { rawValue }
    }

    @Environment(\.theme) private var theme
    @State private var confirmation: Confirmation?

    var body: some View {
        GeometryReader { proxy in
            if proxy.size.width > proxy.size.height {
                wideLayout(panelWidth: min(max(proxy.size.width * 0.32, 250), 380))
            } else {
                tallLayout
            }
        }
        .background(theme.background)
        .navigationTitle(session.kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Options", systemImage: "ellipsis.circle") {
                    Toggle(
                        "Turn board after each move",
                        systemImage: "arrow.triangle.2.circlepath",
                        isOn: $session.turnsBoard
                    )
                }
            }
        }
        .sensoryFeedback(trigger: session.game.moves.count) { old, new in
            guard new > old else { return .selection }
            if session.game.isOver { return .success }
            let isCapture = session.game.position.layout.count
                < session.game.positions[session.game.positions.count - 2].layout.count
            return .impact(weight: isCapture ? .medium : .light)
        }
        .confirmationDialog(
            confirmation == .resign ? "Resign this game?" : "Start over?",
            isPresented: Binding(get: { confirmation != nil }, set: { if !$0 { confirmation = nil } }),
            titleVisibility: .visible,
            presenting: confirmation
        ) { choice in
            switch choice {
            case .resign:
                Button("\(session.kind.name(of: session.game.position.sideToMove)) resigns", role: .destructive) {
                    session.resign()
                }
            case .restart:
                Button("Start over", role: .destructive) { session.restart() }
            }
        }
    }

    // MARK: Layouts

    private var tallLayout: some View {
        VStack(spacing: 12) {
            PlayerBar(session: session, side: session.bottomSide.opponent)
                .padding(.horizontal)
            BoardView(session: session)
                .clipShape(.rect(cornerRadius: 6))
                .padding(.horizontal, 8)
                .layoutPriority(1)
            PlayerBar(session: session, side: session.bottomSide)
                .padding(.horizontal)
            StatusView(session: session)
                .padding(.horizontal)
            MoveStrip(moves: session.game.moveTexts)
            Spacer(minLength: 0)
            controls
                .padding(.horizontal)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: 1000)
        .frame(maxWidth: .infinity)
    }

    private func wideLayout(panelWidth: CGFloat) -> some View {
        HStack(spacing: 20) {
            BoardView(session: session)
                .clipShape(.rect(cornerRadius: 6))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            VStack(spacing: 12) {
                PlayerBar(session: session, side: session.bottomSide.opponent)
                MoveList(moves: session.game.moveTexts)
                StatusView(session: session)
                PlayerBar(session: session, side: session.bottomSide)
                controls
            }
            .frame(width: panelWidth)
        }
        .padding(12)
    }

    /// The buttons, reduced to their icons where the names do not fit.
    private var controls: some View {
        ViewThatFits(in: .horizontal) {
            buttons.labelStyle(.titleAndIcon)
            buttons.labelStyle(.iconOnly)
        }
    }

    private var buttons: some View {
        HStack {
            Button("Undo", systemImage: "arrow.uturn.backward") { session.undo() }
                .disabled(!session.game.canUndo)
            Spacer()
            if !session.game.isOver {
                Button("Resign", systemImage: "flag") { confirmation = .resign }
                Spacer()
            }
            if session.game.isOver {
                Button("Play again", systemImage: "arrow.counterclockwise") { session.restart() }
                    .buttonStyle(.borderedProminent)
            } else {
                Button("Restart", systemImage: "arrow.counterclockwise") { confirmation = .restart }
                    .disabled(!session.game.canUndo)
            }
        }
        .lineLimit(1)
        .buttonStyle(.bordered)
        .tint(theme.tint)
    }
}

/// A player's name, turn marker, and captured pieces.
struct PlayerBar<Position: GamePosition>: View {
    let session: GameSession<Position>
    let side: Side

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .headline) private var iconSize = 30
    @ScaledMetric(relativeTo: .headline) private var capturedSize = 20

    private var isTheirTurn: Bool {
        !session.game.isOver && session.game.position.sideToMove == side
    }

    var body: some View {
        HStack(spacing: 10) {
            PieceView(piece: BoardPiece(shape: session.kind == .chess ? .king : .checker, side: side))
                .frame(width: iconSize, height: iconSize)
            Text(session.kind.name(of: side))
                .font(.headline)
            if isTheirTurn {
                Image(systemName: "circle.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(theme.accent)
                    .accessibilityLabel("Their turn")
            }
            Spacer(minLength: 8)
            captured
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(theme.panel, in: .rect(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(theme.accent, lineWidth: isTheirTurn ? 2 : 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var captured: some View {
        let pieces = session.game.captures(by: side)
        let order = PieceShape.allCases
        let sorted = pieces.sorted {
            order.firstIndex(of: $0.shape)! > order.firstIndex(of: $1.shape)!
        }
        return HStack(spacing: -capturedSize * 0.4) {
            ForEach(Array(sorted.enumerated()), id: \.offset) { _, piece in
                PieceView(piece: piece)
                    .frame(width: capturedSize, height: capturedSize)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Captured: \(pieces.count)")
        .accessibilityIdentifier("captured-\(side.rawValue)")
    }
}

/// Whose turn it is, or how the game ended.
struct StatusView<Position: GamePosition>: View {
    let session: GameSession<Position>

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 2) {
            Text(session.status)
                .font(.system(session.game.isOver ? .title2 : .headline, design: theme.titleDesign).bold())
                .accessibilityIdentifier("status")
            if let outcome = session.game.outcome {
                Text(outcome.reason(in: session.kind))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if session.saveFailed {
                Label("This game could not be saved", systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(theme.board.check)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}
