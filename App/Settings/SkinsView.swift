import GameCore
import SwiftUI

/// The gallery of boards and pieces: complete sets, or a mix of two.
struct SkinsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.theme) private var theme
    @Environment(\.featureAccess) private var access
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var colorScheme

    private var skins: [Skin] { Skin.allCases.filter { access.isUnlocked(.skin($0)) } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 300 : 240), spacing: 16)],
                    spacing: 16
                ) {
                    ForEach(skins) { set($0) }
                }
                VStack(alignment: .leading, spacing: 16) {
                    Text("Mix your own")
                        .font(.system(.title2, design: theme.titleDesign).bold())
                        .accessibilityAddTraits(.isHeader)
                    row("Board", selected: settings.board, identifier: "board") { settings.board = $0 } sample: {
                        BoardSurface(skin: $0, columns: 2, rows: 2)
                    }
                    row("Pieces", selected: settings.pieces, identifier: "pieces") { settings.pieces = $0 } sample: {
                        BoardSample(board: settings.board, pieces: $0, columns: 1, rows: 1)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        // Without this, the title is hard to read over the samples.
        .toolbarBackground(theme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .navigationTitle("Boards and pieces")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // The standard title turns white when dark samples scroll under it,
            // even on a light bar, so this one keeps its own color.
            ToolbarItem(placement: .principal) {
                Text("Boards and pieces")
                    .font(.headline)
                    .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                    .accessibilityAddTraits(.isHeader)
            }
        }
    }

    /// A card in the skin's own colors, which picks its board and its pieces.
    private func set(_ skin: Skin) -> some View {
        let look = skin.look
        let isSelected = settings.board == skin && settings.pieces == skin
        return Button {
            settings.board = skin
            settings.pieces = skin
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                BoardSample(board: skin, pieces: skin, columns: 4, rows: 2)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(skin.title).font(.system(.headline, design: look.titleDesign))
                        Text(skin.detail).font(.footnote).foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 4)
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(look.accent)
                    }
                }
                .padding(14)
            }
            .background(look.panel)
            .clipShape(.rect(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(isSelected ? look.accent : .clear, lineWidth: 3)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(skin.title). \(skin.detail)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("skin-\(skin.rawValue)")
    }

    private func row<Sample: View>(
        _ title: LocalizedStringKey, selected: Skin, identifier: String,
        select: @escaping (Skin) -> Void, @ViewBuilder sample: @escaping (Skin) -> Sample
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 12)], alignment: .leading, spacing: 12) {
                ForEach(skins) { skin in
                    let isSelected = skin == selected
                    Button { select(skin) } label: {
                        sample(skin)
                            .aspectRatio(1, contentMode: .fit)
                            .clipShape(.rect(cornerRadius: 12))
                            .padding(4)
                            .overlay {
                                RoundedRectangle(cornerRadius: 16)
                                    .strokeBorder(isSelected ? theme.accent : .clear, lineWidth: 3)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(skin.title)
                    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                    .accessibilityIdentifier("\(identifier)-\(skin.rawValue)")
                }
            }
        }
    }
}

/// The gallery on its own, for opening it from a game or the home screen.
struct SkinsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            SkinsView()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        .tint(theme.tint)
    }
}

/// A few squares and pieces that show off a look.
struct BoardSample: View {
    let board: Skin
    let pieces: Skin
    var columns = 4
    var rows = 2

    private static let lineup: [[BoardPiece]] = [
        [
            BoardPiece(shape: .knight, side: .black), BoardPiece(shape: .king, side: .black),
            BoardPiece(shape: .bishop, side: .black), BoardPiece(shape: .checker, side: .dark),
        ],
        [
            BoardPiece(shape: .crownedChecker, side: .light), BoardPiece(shape: .rook, side: .white),
            BoardPiece(shape: .queen, side: .white), BoardPiece(shape: .knight, side: .white),
        ],
    ]

    var body: some View {
        BoardSurface(skin: board, columns: columns, rows: rows)
            .aspectRatio(CGFloat(columns) / CGFloat(rows), contentMode: .fit)
            .overlay {
                Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                    ForEach(0..<rows, id: \.self) { row in
                        GridRow {
                            ForEach(0..<columns, id: \.self) { column in
                                PieceView(piece: Self.lineup[rows == 1 ? 1 : row][columns == 1 ? 3 : column])
                                    .padding(3)
                            }
                        }
                    }
                }
            }
            .environment(\.theme, Theme(board: board, pieces: pieces))
            .accessibilityHidden(true)
    }
}
