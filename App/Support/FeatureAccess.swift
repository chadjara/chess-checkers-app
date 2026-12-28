import GameCore
import SwiftUI

/// The one place that decides which features are available. Everything is
/// unlocked in this version.
struct FeatureAccess: Sendable {
    enum Feature: Hashable, Sendable {
        case twoPlayer(GameKind)
        case computer(GameKind, Difficulty)
        case guide(String)
        case lesson(String)
        case puzzle(String)
        case campaign(GameKind)
        case coach
        case skin(Skin)
    }

    func isUnlocked(_ feature: Feature) -> Bool { true }
}

extension EnvironmentValues {
    @Entry var featureAccess = FeatureAccess()
}
