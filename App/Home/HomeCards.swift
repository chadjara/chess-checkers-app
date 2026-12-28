import GameCore
import SwiftUI

/// One game on the home screen.
struct GameCard: View {
    struct Unfinished: Identifiable {
        var slot: GameSlot
        var moves: Int
        var opponent: ComputerOpponent?
        var id: GameSlot { slot }
    }

    let kind: GameKind
    let unfinished: [Unfinished]
    let resume: (GameSlot) -> Void
    let start: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var symbolWidth = 28

    /// Saves height on phones, so more of the home screen shows at once.
    private var isShort: Bool { widthClass == .compact && !typeSize.isAccessibilitySize }

    private var shapes: [PieceShape] {
        kind == .chess ? [.knight, .queen, .king, .rook] : [.checker, .crownedChecker, .checker, .crownedChecker]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            banner
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(kind.title)
                        .font(.system(.title, design: theme.titleDesign).bold())
                        .accessibilityAddTraits(.isHeader)
                    if isShort {
                        Spacer()
                        startButton
                    }
                }
                ForEach(unfinished) { game in
                    Button { resume(game.slot) } label: { resumeLabel(game) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("continue-\(game.slot.name(for: kind))")
                }
                if !isShort { startButton }
            }
            .padding(isShort ? 14 : 18)
        }
        .background(theme.panel, in: .rect(cornerRadius: 20))
        .clipShape(.rect(cornerRadius: 20))
    }

    private var startButton: some View {
        Button(action: start) {
            Text("New game").frame(maxWidth: isShort ? nil : .infinity)
        }
        .prominentButton()
        .controlSize(.large)
        .accessibilityIdentifier("new-\(kind.rawValue)")
    }

    private func resumeLabel(_ game: Unfinished) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol(for: game.slot))
                .foregroundStyle(theme.accent)
                .frame(width: symbolWidth)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title(for: game.slot))
                    .font(.subheadline.weight(.semibold))
                Text(detail(game))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(theme.background, in: .rect(cornerRadius: 12))
        .contentShape(Rectangle())
    }

    private func symbol(for slot: GameSlot) -> String {
        switch slot {
        case .ranked: "trophy.fill"
        case .computer: "desktopcomputer"
        case .twoPlayer: "person.2.fill"
        }
    }

    private func title(for slot: GameSlot) -> LocalizedStringKey {
        switch slot {
        case .ranked: "Continue ranked game"
        case .computer: "Continue against the computer"
        case .twoPlayer: "Continue two-player game"
        }
    }

    private func detail(_ game: Unfinished) -> String {
        guard let opponent = game.opponent else { return String(localized: "Moves played: \(game.moves)") }
        return String(localized: "\(opponent.level.title), moves played: \(game.moves)")
    }

    /// A slice of the board with a few pieces on it.
    private var banner: some View {
        HStack(spacing: 0) {
            ForEach(Array(shapes.enumerated()), id: \.offset) { index, shape in
                PieceView(piece: BoardPiece(shape: shape, side: index < 2 ? .first : .second))
                    .padding(isShort ? 5 : 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .aspectRatio(isShort ? 1.5 : 1, contentMode: .fit)
            }
        }
        .background {
            BoardSurface(
                skin: theme.board.skin, columns: shapes.count, rows: 1,
                pattern: kind == .checkers ? .allDark : .darkFirst)
        }
        .accessibilityHidden(true)
    }
}

/// A way into the guides, the training ground, or the puzzles, with progress so far.
struct LearnCard: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let symbol: String
    let done: Int
    let total: Int
    let identifier: String
    let open: () -> Void

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .title2) private var iconSize = 52

    var body: some View {
        Button(action: open) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(theme.board.badge)
                    .frame(width: iconSize, height: iconSize)
                    .background(theme.board.badgeFill, in: .rect(cornerRadius: 14))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(.title3, design: theme.titleDesign).bold())
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                    Text("\(done) of \(total) finished").font(.footnote).foregroundStyle(theme.accent)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(16)
            // Cards side by side are all as tall as the tallest.
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.panel, in: .rect(cornerRadius: 20))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(identifier)
    }
}
