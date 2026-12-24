import GameCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(\.featureAccess) private var access

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Group {
                    Section("Appearance") {
                        Picker("Appearance", selection: $settings.appearance) {
                            ForEach(AppSettings.Appearance.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                    Section("Board") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 12)], spacing: 16) {
                            ForEach(BoardStyle.allCases) { style in
                                if access.isUnlocked(.boardStyle(style)) { swatch(style) }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    Section {
                        Toggle("Coach", isOn: $settings.coach)
                        Toggle("Show legal moves", isOn: $settings.showsLegalMoves)
                        Toggle("Turn board after each move", isOn: $settings.turnsBoard)
                    } header: {
                        Text("Playing")
                    } footer: {
                        Text("""
                            Coach adds a light bulb to your games. Tap it for a suggested move and the reason for it. \
                            Turning the board applies when two people share this device.
                            """)
                    }
                    Section {
                    } footer: {
                        Text("Everything stays on this device. No account, no ads, no tracking.")
                    }
                }
                .listRowBackground(theme.panel)
            }
            .scrollContentBackground(.hidden)
            .background(theme.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(theme.tint)
        .preferredColorScheme(settings.appearance.colorScheme)
    }

    private func swatch(_ style: BoardStyle) -> some View {
        let isSelected = settings.board == style
        return Button {
            settings.board = style
        } label: {
            VStack(spacing: 6) {
                Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                    ForEach(0..<2, id: \.self) { row in
                        GridRow {
                            ForEach(0..<2, id: \.self) { column in
                                ZStack {
                                    Rectangle().fill(row == column ? style.lightSquare : style.darkSquare)
                                    if row != column {
                                        PieceView(piece: BoardPiece(
                                            shape: row == 0 ? .queen : .knight, side: row == 0 ? .black : .white))
                                            .padding(3)
                                    }
                                }
                                .aspectRatio(1, contentMode: .fit)
                            }
                        }
                    }
                }
                .clipShape(.rect(cornerRadius: 10))
                .overlay {
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(isSelected ? theme.tint : .clear, lineWidth: 3)
                }
                Label {
                    Text(style.title)
                } icon: {
                    if isSelected { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                .font(.footnote.weight(isSelected ? .semibold : .regular))
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(style.title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("board-\(style.rawValue)")
    }
}
