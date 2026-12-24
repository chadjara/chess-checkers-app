import SwiftUI

/// The moves in one row, for tall screens. It stays scrolled to the newest.
struct MoveStrip: View {
    let moves: [String]

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(moves.enumerated()), id: \.offset) { index, move in
                        HStack(spacing: 4) {
                            if index.isMultiple(of: 2) {
                                Text("\(index / 2 + 1).").foregroundStyle(.secondary)
                            }
                            Text(move).fontWeight(index == moves.count - 1 ? .bold : .regular)
                        }
                        .id(index)
                    }
                }
                .font(.callout.monospacedDigit())
                .padding(.horizontal)
            }
            .frame(minHeight: 28)
            .onAppear { reader.scrollTo(moves.count - 1, anchor: .trailing) }
            .onChange(of: moves.count) { _, count in
                withCalmAnimation(.default) { reader.scrollTo(count - 1, anchor: .trailing) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Moves")
    }
}

/// The moves in numbered rows, for wide screens.
struct MoveList: View {
    let moves: [String]

    @Environment(\.theme) private var theme

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                    ForEach(0..<((moves.count + 1) / 2), id: \.self) { row in
                        GridRow {
                            Text("\(row + 1).").foregroundStyle(.secondary)
                            cell(row * 2)
                            cell(row * 2 + 1)
                        }
                        .id(row)
                    }
                }
                .font(.callout.monospacedDigit())
                .padding(12)
            }
            .overlay {
                if moves.isEmpty {
                    Text("Moves appear here")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            // Runs on first layout and again whenever rotation or resizing changes the height.
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { _ in
                reader.scrollTo((moves.count - 1) / 2, anchor: .bottom)
            }
            .onChange(of: moves.count) { _, count in
                withCalmAnimation(.default) { reader.scrollTo((count - 1) / 2, anchor: .bottom) }
            }
        }
        .frame(maxWidth: .infinity)
        .background(theme.panel, in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Moves")
    }

    @ViewBuilder
    private func cell(_ index: Int) -> some View {
        Text(index < moves.count ? moves[index] : "")
            .fontWeight(index == moves.count - 1 ? .bold : .regular)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
