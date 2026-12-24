import GameCore
import SwiftUI

/// Chooses who to play, how strong the computer is, and which side to take.
struct NewGameSheet: View {
    struct Setup: Hashable {
        var opponent: ComputerOpponent?
    }

    let kind: GameKind
    /// The kinds of game that would be replaced by a new one.
    let inProgress: Set<GameSlot>
    let start: (Setup) -> Void

    private enum Choice: Hashable { case first, second, random }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(\.featureAccess) private var access
    @AppStorage("lastOpponent") private var slot = GameSlot.computer
    @AppStorage("lastLevel") private var level = Difficulty.first.rawValue
    @State private var side = Choice.first

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Picker("Opponent", selection: $slot) {
                            Text("Computer").tag(GameSlot.computer)
                            Text("Two players").tag(GameSlot.twoPlayer)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    } footer: {
                        if slot == .twoPlayer { Text("Take turns on this device.") }
                    }
                    if slot == .computer {
                        Section {
                            Picker("Play as", selection: $side) {
                                Text(kind.name(of: .first)).tag(Choice.first)
                                Text(kind.name(of: .second)).tag(Choice.second)
                                Text("Surprise me").tag(Choice.random)
                            }
                        } footer: {
                            Text("\(kind.name(of: .first)) moves first.")
                        }
                        Section("Level") {
                            ForEach(Difficulty.allCases, id: \.self) { option in
                                if access.isUnlocked(.computer(kind, option)) { row(option) }
                            }
                        }
                    }
                }
                .listRowBackground(theme.panel)
            }
            .scrollContentBackground(.hidden)
            .background(theme.background)
            .navigationTitle("New \(kind.title.lowercased()) game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    if inProgress.contains(slot) {
                        Text("This replaces your game in progress.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        dismiss()
                        start(setup)
                    } label: {
                        Text("Start game").frame(maxWidth: .infinity)
                    }
                    .prominentButton()
                    .controlSize(.large)
                    .accessibilityIdentifier("start-game")
                }
                .padding()
                .background(theme.background)
            }
        }
        .tint(theme.tint)
    }

    private func row(_ option: Difficulty) -> some View {
        Button {
            level = option.rawValue
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(option.rawValue). \(option.title)").font(.headline)
                    Text(option.detail).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "checkmark")
                    .fontWeight(.semibold)
                    .foregroundStyle(theme.tint)
                    .opacity(level == option.rawValue ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(level == option.rawValue ? .isSelected : [])
        .accessibilityIdentifier("level-\(option.rawValue)")
    }

    private var setup: Setup {
        guard slot == .computer else { return Setup(opponent: nil) }
        let player: Side = switch side {
        case .first: .first
        case .second: .second
        case .random: Bool.random() ? .first : .second
        }
        return Setup(opponent: ComputerOpponent(
            level: Difficulty(rawValue: level) ?? .first, side: player.opponent))
    }
}
