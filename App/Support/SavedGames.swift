import Foundation
import GameCore
import OSLog

/// Games against the computer, games between two people, and ranked games are
/// kept apart, so one of each can be in progress.
enum GameSlot: String, CaseIterable, Sendable {
    case ranked
    case computer
    case twoPlayer = "two-player"

    init(_ opponent: ComputerOpponent?, _ ranked: RankedMatch?) {
        self = ranked != nil ? .ranked : opponent == nil ? .twoPlayer : .computer
    }

    func name(for kind: GameKind) -> String { "\(kind.rawValue)-\(rawValue)" }
}

/// A game that can be continued.
struct UnfinishedGame<Position: GamePosition>: Sendable {
    var game: Game<Position>
    var opponent: ComputerOpponent?
    var ranked: RankedMatch?
}

/// The app's saved games, stored only on this device.
struct SavedGames: Sendable {
    let store: GameStore

    private static let log = Logger(subsystem: "ChessCheckers", category: "SavedGames")

    static let standard = SavedGames(
        store: GameStore(directory: URL.applicationSupportDirectory.appending(path: "Games"))
    )

    /// The game in progress, or nil if there is none or it cannot be read.
    func unfinishedGame<Position: GamePosition>(_ slot: GameSlot, _: Position.Type) -> UnfinishedGame<Position>? {
        do {
            guard let saved = try store.load(slot.name(for: Position.kind)),
                  GameSlot(saved.opponent, saved.ranked) == slot else { return nil }
            let game = try Game<Position>(restoring: saved)
            guard !game.isOver, !game.moves.isEmpty else { return nil }
            return UnfinishedGame(game: game, opponent: saved.opponent, ranked: saved.ranked)
        } catch {
            Self.log.error("Could not load a saved game: \(error)")
            return nil
        }
    }

    /// Returns false if the game could not be saved.
    func save<Position: GamePosition>(
        _ game: Game<Position>, against opponent: ComputerOpponent?, ranked: RankedMatch?
    ) -> Bool {
        do {
            var saved = game.saved
            saved.opponent = opponent
            saved.ranked = ranked
            try store.save(saved, as: GameSlot(opponent, ranked).name(for: Position.kind))
            return true
        } catch {
            Self.log.error("Could not save a game: \(error)")
            return false
        }
    }

    #if DEBUG
    /// Lets UI tests start from known games, passed in as JSON.
    @MainActor
    func replaceForTesting() {
        guard let json = ProcessInfo.processInfo.environment["TEST_SAVES"] else { return }
        do {
            for kind in GameKind.allCases {
                for slot in GameSlot.allCases { try store.delete(slot.name(for: kind)) }
            }
            let games = try JSONDecoder().decode([String: SavedGame].self, from: Data(json.utf8))
            for (slot, game) in games { try store.save(game, as: slot) }
            AppSettings.reset()
            ProgressTracker.deleteForTesting()
            CampaignTracker.deleteForTesting()
        } catch {
            fatalError("Bad TEST_SAVES: \(error)")
        }
    }
    #endif
}
