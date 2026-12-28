import Foundation
import GameCore
import OSLog

/// Which guides, lessons, and puzzles are finished, saved as soon as that changes.
@MainActor
@Observable
final class ProgressTracker {
    private(set) var progress: LearningProgress

    private static let log = Logger(subsystem: "ChessCheckers", category: "Progress")
    private static let file = URL.applicationSupportDirectory.appending(path: "progress.json")

    init() {
        progress = .load(from: Self.file)
    }

    func contains(_ key: String) -> Bool { progress.contains(key) }

    func finish(_ key: String) {
        guard !progress.contains(key) else { return }
        progress.finish(key)
        do {
            try progress.save(to: Self.file)
        } catch {
            Self.log.error("Could not save progress: \(error)")
        }
    }

    #if DEBUG
    static func deleteForTesting() {
        try? FileManager.default.removeItem(at: file)
    }
    #endif
}
