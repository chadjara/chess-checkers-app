import Foundation
import GameCore
import OSLog

/// The app's saved games, stored only on this device.
struct SavedGames: Sendable {
    let store: GameStore

    private static let log = Logger(subsystem: "ChessCheckers", category: "SavedGames")

    static let standard = SavedGames(
        store: GameStore(directory: URL.applicationSupportDirectory.appending(path: "Games"))
    )

    static func slot(for kind: GameKind) -> String { "\(kind.rawValue)-two-player" }

    /// The game in progress, or nil if there is none or it cannot be read.
    func unfinishedGame<Position: GamePosition>(_: Position.Type) -> Game<Position>? {
        do {
            guard let saved = try store.load(Self.slot(for: Position.kind)) else { return nil }
            let game = try Game<Position>(restoring: saved)
            return game.isOver || game.moves.isEmpty ? nil : game
        } catch {
            Self.log.error("Could not load a saved game: \(error)")
            return nil
        }
    }

    /// Returns false if the game could not be saved.
    func save<Position: GamePosition>(_ game: Game<Position>) -> Bool {
        do {
            try store.save(game.saved, as: Self.slot(for: Position.kind))
            return true
        } catch {
            Self.log.error("Could not save a game: \(error)")
            return false
        }
    }

    #if DEBUG
    /// Lets UI tests start from known games, passed in as JSON.
    func replaceForTesting() {
        guard let json = ProcessInfo.processInfo.environment["TEST_SAVES"] else { return }
        do {
            for kind in GameKind.allCases { try store.delete(Self.slot(for: kind)) }
            let games = try JSONDecoder().decode([String: SavedGame].self, from: Data(json.utf8))
            for (slot, game) in games { try store.save(game, as: slot) }
            UserDefaults.standard.removeObject(forKey: BoardTurning.key)
        } catch {
            fatalError("Bad TEST_SAVES: \(error)")
        }
    }
    #endif
}
