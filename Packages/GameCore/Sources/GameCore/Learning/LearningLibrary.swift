import Foundation

/// The guides, lessons, and puzzles that ship with the app, read from local files.
public enum LearningLibrary {
    public static let guides: [Guide] = load("guides")
    public static let lessons: [Lesson] = load("lessons")
    public static let puzzles: [Puzzle] = load("puzzles")
    public static let chapters: [Chapter] = load("campaign")

    public static func guides(for game: GameKind) -> [Guide] {
        guides.filter { $0.game == game }
    }

    public static func lessons(for game: GameKind) -> [Lesson] {
        lessons.filter { $0.game == game }
    }

    public static func puzzles(for game: GameKind, _ difficulty: Puzzle.Difficulty) -> [Puzzle] {
        puzzles.filter { $0.game == game && $0.difficulty == difficulty }
    }

    private static func load<Item: Decodable>(_ name: String) -> [Item] {
        do {
            guard let url = Bundle.module.url(forResource: name, withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try JSONDecoder().decode([Item].self, from: Data(contentsOf: url))
        } catch {
            // The files are part of the app and are checked by tests.
            fatalError("\(name).json cannot be read: \(error)")
        }
    }
}

/// Which guides, lessons, and puzzles are finished, kept in one small file.
public struct LearningProgress: Codable, Equatable, Sendable {
    public private(set) var finished: Set<String> = []

    public init() {}

    public static func key(_ guide: Guide) -> String { "guide:\(guide.id)" }
    public static func key(learn lesson: Lesson) -> String { "learn:\(lesson.id)" }
    public static func key(stop lesson: Lesson) -> String { "stop:\(lesson.id)" }
    public static func key(use lesson: Lesson) -> String { "use:\(lesson.id)" }
    public static func key(_ puzzle: Puzzle) -> String { "puzzle:\(puzzle.id)" }

    public func contains(_ key: String) -> Bool { finished.contains(key) }
    public mutating func finish(_ key: String) { finished.insert(key) }

    /// An unreadable or missing file counts as no progress.
    public static func load(from url: URL) -> LearningProgress {
        guard let data = try? Data(contentsOf: url) else { return LearningProgress() }
        return (try? JSONDecoder().decode(LearningProgress.self, from: data)) ?? LearningProgress()
    }

    public func save(to url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}
