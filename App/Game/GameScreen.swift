import GameCore
import SwiftUI

/// A game: the board, both players, the moves, and the controls.
struct GameScreen<Position: CoachedPosition>: View {
    let session: GameSession<Position>

    private enum Confirmation: String, Identifiable {
        case resign, restart
        var id: String { rawValue }
    }

    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.goHome) private var goHome
    @Environment(\.featureAccess) private var access
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(AppSettings.self) private var settings
    @State private var confirmation: Confirmation?
    @State private var isShowingSkins = false

    var body: some View {
        GeometryReader { proxy in
            if proxy.size.width > proxy.size.height {
                wideLayout(panelWidth: min(max(proxy.size.width * 0.32, 250), 380))
            } else {
                tallLayout
            }
        }
        .background(theme.background)
        .navigationTitle(session.ranked == nil ? session.kind.title : String(localized: "Ranked \(session.kind.title.lowercased())"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Options", systemImage: "ellipsis.circle") {
                    Button("Boards and pieces", systemImage: "paintpalette") { isShowingSkins = true }
                    if session.opponent == nil {
                        Toggle(
                            "Turn board after each move",
                            systemImage: "arrow.triangle.2.circlepath",
                            isOn: Bindable(settings).turnsBoard
                        )
                    }
                }
            }
        }
        .sheet(isPresented: $isShowingSkins) { SkinsSheet() }
        .onChange(of: settings.turnsBoard) { session.turnBoard() }
        .onAppear { session.resume() }
        .onDisappear { session.pause() }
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
                Button("\(session.kind.name(of: session.resigningSide)) resigns", role: .destructive) {
                    session.resign()
                }
            case .restart:
                Button("Start over", role: .destructive) { session.restart() }
            }
        } message: { choice in
            if choice == .resign, session.ranked != nil { Text("This counts as a loss.") }
        }
    }

    // MARK: Layouts

    @ViewBuilder
    private var tallLayout: some View {
        if typeSize.isAccessibilitySize {
            // Very large text needs more room than the screen has.
            ScrollView { tallContent }
        } else {
            tallContent
        }
    }

    private var tallContent: some View {
        VStack(spacing: 12) {
            PlayerBar(session: session, side: session.board.bottomSide.opponent)
                .padding(.horizontal)
            BoardView(board: session.board)
                .boardFrame()
                .padding(.horizontal, 8)
                .layoutPriority(1)
            PlayerBar(session: session, side: session.board.bottomSide)
                .padding(.horizontal)
            if let hint = session.hint {
                HintView(title: session.hintTitle ?? "", text: hint.explanation) { session.dismissHint() }
                    .padding(.horizontal)
            } else {
                StatusView(session: session)
                    .padding(.horizontal)
                MoveStrip(moves: session.game.moveTexts)
            }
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
            BoardView(board: session.board)
                .boardFrame()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Group {
                if typeSize.isAccessibilitySize {
                    ScrollView { panel(MoveStrip(moves: session.game.moveTexts)) }
                } else {
                    panel(MoveList(moves: session.game.moveTexts))
                }
            }
            .frame(width: panelWidth)
        }
        .padding(12)
    }

    /// Everything beside the board on a wide screen.
    private func panel(_ moves: some View) -> some View {
        VStack(spacing: 12) {
            PlayerBar(session: session, side: session.board.bottomSide.opponent)
            moves
            if let hint = session.hint {
                HintView(title: session.hintTitle ?? "", text: hint.explanation) { session.dismissHint() }
            } else {
                StatusView(session: session)
            }
            PlayerBar(session: session, side: session.board.bottomSide)
            controls
        }
    }

    /// The buttons, reduced to their icons where the names do not fit.
    private var controls: some View {
        ViewThatFits(in: .horizontal) {
            anyButtons.labelStyle(.titleAndIcon)
            anyButtons.labelStyle(.iconOnly)
        }
    }

    private var anyButtons: some View {
        Group {
            if session.ranked == nil { buttons } else { rankedButtons }
        }
        .lineLimit(1)
        .buttonStyle(.bordered)
        .tint(theme.tint)
    }

    /// A ranked game can only be played on or resigned.
    private var rankedButtons: some View {
        HStack {
            Spacer()
            if session.game.isOver {
                Button("Continue", systemImage: "arrow.right") { dismiss() }
                    .prominentButton()
                    .accessibilityIdentifier("finish-ranked")
            } else {
                Button("Resign", systemImage: "flag") { confirmation = .resign }
            }
            Spacer()
        }
    }

    private var buttons: some View {
        HStack {
            Button("Undo", systemImage: "arrow.uturn.backward") { session.undo() }
                .disabled(!session.canUndo)
            Spacer()
            if settings.coach, access.isUnlocked(.coach), !session.game.isOver {
                Button("Hint", systemImage: "lightbulb") { session.showHint() }
                    .disabled(session.isComputersTurn || session.isFindingHint)
                    .symbolEffect(.pulse, isActive: session.isFindingHint)
                Spacer()
            }
            if !session.game.isOver {
                Button("Resign", systemImage: "flag") { confirmation = .resign }
                Spacer()
            }
            if session.game.isOver {
                Button("Main menu", systemImage: "house", action: goHome)
                    .accessibilityIdentifier("finish-home")
                Spacer()
                Button("Play again", systemImage: "arrow.counterclockwise") { session.restart() }
                    .prominentButton()
            } else {
                Button("Restart", systemImage: "arrow.counterclockwise") { confirmation = .restart }
                    .disabled(!session.game.canUndo)
            }
        }
    }
}

/// A player's name, turn marker, and captured pieces.
struct PlayerBar<Position: CoachedPosition>: View {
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
            VStack(alignment: .leading, spacing: 0) {
                Text(session.kind.name(of: side))
                    .font(.headline)
                if let opponent = session.opponent {
                    Text(side == opponent.side ? "Computer, \(opponent.level.title)" : "You")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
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
struct StatusView<Position: CoachedPosition>: View {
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
            if let result = session.rankedResult { RankedResultView(result: result) }
            if session.saveFailed {
                Label("This game could not be saved", systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(theme.warning)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}

/// The coach's suggestion, with the reason for it.
struct HintView: View {
    let title: String
    let text: String
    let dismiss: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lightbulb.fill")
                .foregroundStyle(theme.accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(text).font(.subheadline)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("hint")
            Button("Close hint", systemImage: "xmark", action: dismiss)
                .labelStyle(.iconOnly)
                .foregroundStyle(.secondary)
                .frame(minWidth: 44, minHeight: 44, alignment: .topTrailing)
        }
        .padding(12)
        .background(theme.panel, in: .rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(theme.accent.opacity(0.6)) }
    }
}
