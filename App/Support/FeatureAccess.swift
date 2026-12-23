import GameCore
import SwiftUI

/// The one place that decides which features are available. Everything is
/// unlocked in this version.
struct FeatureAccess: Sendable {
    enum Feature: Hashable, Sendable {
        case twoPlayer(GameKind)
    }

    func isUnlocked(_ feature: Feature) -> Bool { true }
}

extension EnvironmentValues {
    @Entry var featureAccess = FeatureAccess()
}
