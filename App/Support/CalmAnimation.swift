import SwiftUI

/// Animates a change, or makes it at once if the player asked for less motion.
@MainActor
func withCalmAnimation(_ animation: Animation, _ change: () -> Void) {
    withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : animation, change)
}
