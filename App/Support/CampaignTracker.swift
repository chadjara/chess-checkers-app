import Foundation
import GameCore
import OSLog

/// The player's ratings and ranks, saved on this device as soon as they change.
@MainActor
@Observable
final class CampaignTracker {
    private(set) var progress: CampaignProgress

    private static let log = Logger(subsystem: "ChessCheckers", category: "Campaign")
    private static let file = URL.applicationSupportDirectory.appending(path: "campaign.json")

    init() {
        do {
            progress = try CampaignProgress.load(from: Self.file) ?? CampaignProgress()
        } catch {
            Self.log.error("Could not load the campaign: \(error)")
            progress = CampaignProgress()
        }
    }

    subscript(_ kind: GameKind) -> RankedRecord { progress[kind] }

    /// Counts a finished game, or returns nil if it was counted before.
    func finish(
        _ match: RankedMatch, in kind: GameKind, against level: Difficulty, score: MatchScore
    ) -> RankedResult? {
        guard let result = progress[kind].finish(match, against: level, score: score) else { return nil }
        do {
            try progress.save(to: Self.file)
        } catch {
            Self.log.error("Could not save the campaign: \(error)")
        }
        return result
    }

    #if DEBUG
    static func deleteForTesting() {
        try? FileManager.default.removeItem(at: file)
    }
    #endif
}
