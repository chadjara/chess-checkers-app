import SwiftUI

/// Leaves any screen for the main menu. Games are saved after every move, so
/// nothing is lost and a game can be continued from there.
struct HomeButton: View {
    let action: () -> Void

    var body: some View {
        Button("Main menu", systemImage: "house", action: action)
            .labelStyle(.iconOnly)
            .accessibilityIdentifier("main-menu")
    }
}

extension EnvironmentValues {
    /// Returns to the main menu.
    @Entry var goHome: @MainActor @Sendable () -> Void = {}
}
