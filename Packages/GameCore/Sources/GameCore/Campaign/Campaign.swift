import Foundation

/// One chapter of the campaign: a famous play from both sides, a few puzzles,
/// and a ranked game.
public struct Chapter: Decodable, Hashable, Sendable, Identifiable {
    public let id: String
    public let game: GameKind
    public let title: String
    public let intro: String
    /// The ids of the lesson and the puzzles.
    public let lesson: String
    public let puzzles: [String]
    /// The opponent in the chapter's game, and the side the player takes.
    public let level: Difficulty
    public let side: Side
}

/// Marks a saved game as ranked.
public struct RankedMatch: Codable, Hashable, Sendable {
    /// Lets each game count only once.
    public let id: UUID
    /// The chapter this game belongs to, or nil for a free ranked game.
    public let chapter: String?

    public init(id: UUID = UUID(), chapter: String? = nil) {
        self.id = id
        self.chapter = chapter
    }
}

/// What a ranked game did to the rating.
public struct RankedResult: Codable, Hashable, Sendable {
    public let level: Difficulty
    public let score: MatchScore
    public let before: Int
    public let after: Int
    /// The rank this game earned for the first time, if any.
    public let newRank: Rank?

    public var change: Int { after - before }
}

/// A player's standing in one game.
public struct RankedRecord: Codable, Equatable, Sendable {
    public private(set) var rating = Rating.start
    public private(set) var bestRating = Rating.start
    public private(set) var wins = 0
    public private(set) var draws = 0
    public private(set) var losses = 0
    /// The chapters whose game was won or drawn.
    public private(set) var passed: Set<String> = []
    /// The latest results, newest last.
    public private(set) var recent: [RankedResult] = []
    private var lastMatch: UUID?

    public init() {}

    /// A rank is kept once earned, even if the rating drops later.
    public var rank: Rank { Rank(rating: bestRating) }
    public var gamesPlayed: Int { wins + draws + losses }

    /// The side to take next, so that the player gets both equally often.
    public var nextSide: Side { gamesPlayed.isMultiple(of: 2) ? .first : .second }

    /// Counts a finished game. Returns nil if it was counted before.
    public mutating func finish(_ match: RankedMatch, against level: Difficulty, score: MatchScore) -> RankedResult? {
        guard match.id != lastMatch else { return nil }
        lastMatch = match.id
        let before = rating
        let oldRank = rank
        rating += Rating.change(rating, against: level.rating, score: score, gamesPlayed: gamesPlayed)
        bestRating = max(bestRating, rating)
        switch score {
        case .win: wins += 1
        case .draw: draws += 1
        case .loss: losses += 1
        }
        if let chapter = match.chapter, score != .loss { passed.insert(chapter) }
        let result = RankedResult(
            level: level, score: score, before: before, after: rating, newRank: rank == oldRank ? nil : rank)
        recent = (recent + [result]).suffix(10)
        return result
    }
}

/// The player's standing in both games, kept in one small file.
public struct CampaignProgress: Codable, Equatable, Sendable {
    private var records: [String: RankedRecord] = [:]

    public init() {}

    public subscript(_ game: GameKind) -> RankedRecord {
        get { records[game.rawValue] ?? RankedRecord() }
        set { records[game.rawValue] = newValue }
    }

    /// Returns nil if there is no file yet. Throws if it cannot be read.
    public static func load(from url: URL) throws -> CampaignProgress? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(CampaignProgress.self, from: Data(contentsOf: url))
    }

    public func save(to url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}

/// The path through the chapters.
public enum Campaign {
    public static func chapters(for game: GameKind) -> [Chapter] {
        LearningLibrary.chapters.filter { $0.game == game }
    }

    public static func lesson(of chapter: Chapter) -> Lesson? {
        LearningLibrary.lessons.first { $0.id == chapter.lesson }
    }

    public static func puzzles(of chapter: Chapter) -> [Puzzle] {
        chapter.puzzles.compactMap { id in LearningLibrary.puzzles.first { $0.id == id } }
    }

    /// Lessons and puzzles finished outside the campaign count too.
    public static func isComplete(_ chapter: Chapter, _ learning: LearningProgress, _ record: RankedRecord) -> Bool {
        guard let lesson = lesson(of: chapter) else { return false }
        return record.passed.contains(chapter.id)
            && learning.contains(LearningProgress.key(learn: lesson))
            && learning.contains(LearningProgress.key(stop: lesson))
            && puzzles(of: chapter).allSatisfy { learning.contains(LearningProgress.key($0)) }
    }

    /// A chapter opens when every chapter before it is complete.
    public static func isOpen(_ chapter: Chapter, _ learning: LearningProgress, _ record: RankedRecord) -> Bool {
        chapters(for: chapter.game).prefix { $0.id != chapter.id }.allSatisfy { isComplete($0, learning, record) }
    }
}
