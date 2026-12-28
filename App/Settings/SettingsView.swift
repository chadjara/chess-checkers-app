import GameCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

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
                    Section("Boards and pieces") {
                        NavigationLink {
                            SkinsView().toolbar { done }
                        } label: {
                            HStack(spacing: 14) {
                                BoardSample(board: settings.board, pieces: settings.pieces, columns: 2, rows: 2)
                                    .frame(width: 72)
                                    .clipShape(.rect(cornerRadius: 10))
                                Text(settings.lookTitle)
                            }
                        }
                        .accessibilityIdentifier("open-skins")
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
            .toolbar { done }
        }
        .tint(theme.tint)
    }

    private var done: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button("Done") { dismiss() }
        }
    }
}
