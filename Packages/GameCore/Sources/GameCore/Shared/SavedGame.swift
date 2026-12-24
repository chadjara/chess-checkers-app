import Foundation

/// The on-disk form of a game. It stores only the start and the moves, so
/// history, undo, and draw counts are all rebuilt exactly when it is loaded.
public struct SavedGame: Codable, Equatable, Sendable {
    public static let currentVersion = 1

    public var version: Int
    public var kind: GameKind
    public var start: String
    public var moves: [String]
    public var resignedBy: Side?
    /// The computer player, or nil when two people are playing.
    public var opponent: ComputerOpponent?
    /// Set when the game counts toward the player's rating.
    public var ranked: RankedMatch?

    public init(
        version: Int = SavedGame.currentVersion,
        kind: GameKind,
        start: String,
        moves: [String],
        resignedBy: Side? = nil,
        opponent: ComputerOpponent? = nil,
        ranked: RankedMatch? = nil
    ) {
        self.version = version
        self.kind = kind
        self.start = start
        self.moves = moves
        self.resignedBy = resignedBy
        self.opponent = opponent
        self.ranked = ranked
    }
}

/// Which side the computer plays, and how well.
public struct ComputerOpponent: Codable, Hashable, Sendable {
    public var level: Difficulty
    public var side: Side

    public init(level: Difficulty, side: Side) {
        self.level = level
        self.side = side
    }
}

extension Game {
    public var saved: SavedGame {
        SavedGame(
            kind: Position.kind,
            start: start.notation,
            moves: moves.map(\.notation),
            resignedBy: resignedBy
        )
    }

    /// Rebuilds a game by replaying its moves. Every move is checked, so a
    /// damaged save throws instead of producing an impossible position.
    public init(restoring saved: SavedGame) throws {
        guard saved.version == SavedGame.currentVersion else {
            throw GameError.unsupportedVersion(saved.version)
        }
        guard saved.kind == Position.kind else {
            throw GameError.wrongGame(saved.kind)
        }
        self.init(start: try Position(notation: saved.start))
        for text in saved.moves {
            guard let move = Position.Move(notation: text) else {
                throw GameError.illegalMove(text)
            }
            try play(move)
        }
        if let side = saved.resignedBy {
            try resign(side)
        }
    }
}

/// Reads and writes saved games as JSON files in one folder.
public struct GameStore: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public func save(_ game: SavedGame, as name: String) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        // Atomic, so an interrupted save leaves the previous one intact.
        try encoder.encode(game).write(to: url(for: name), options: .atomic)
    }

    /// Returns nil when nothing is saved under `name`.
    public func load(_ name: String) throws -> SavedGame? {
        let url = url(for: name)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(SavedGame.self, from: Data(contentsOf: url))
    }

    public func delete(_ name: String) throws {
        let url = url(for: name)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.removeItem(at: url)
    }

    private func url(for name: String) -> URL {
        directory.appendingPathComponent(name).appendingPathExtension("json")
    }
}
