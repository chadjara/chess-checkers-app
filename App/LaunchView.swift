import GameCore
import SwiftUI

/// The first screen. Phase 2 replaces it with the game picker.
struct LaunchView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "crown")
                .font(.largeTitle)
                .accessibilityHidden(true)
            Text("Crownhead")
                .font(.largeTitle.bold())
            Text(GameKind.allCases.map(\.title).formatted())
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

extension GameKind {
    var title: String {
        switch self {
        case .chess: String(localized: "Chess")
        case .checkers: String(localized: "Checkers")
        }
    }
}

#Preview {
    LaunchView()
}
