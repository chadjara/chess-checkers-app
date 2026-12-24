import Foundation
import Testing

@testable import GameCore

struct CampaignTests {
    // MARK: Chapters

    @Test(arguments: GameKind.allCases)
    func chaptersUseEveryLessonAndPuzzleOnce(_ game: GameKind) {
        let chapters = Campaign.chapters(for: game)
        #expect(chapters.map(\.lesson).sorted() == LearningLibrary.lessons(for: game).map(\.id).sorted())
        #expect(chapters.flatMap(\.puzzles).sorted()
            == LearningLibrary.puzzles.filter { $0.game == game }.map(\.id).sorted())
        for chapter in chapters { #expect(Campaign.puzzles(of: chapter).count == chapter.puzzles.count) }
        // Opponents and puzzles only get harder, from the first level to the last.
        #expect(chapters.map(\.level.rawValue) == chapters.map(\.level.rawValue).sorted())
        #expect(chapters.first?.level == .first && chapters.last?.level == .fifth)
        let difficulties = chapters.flatMap(Campaign.puzzles).map(\.difficulty.rawValue)
        #expect(difficulties == difficulties.sorted())
    }

    @Test func chaptersOpenInOrder() throws {
        let chapters = Campaign.chapters(for: .chess)
        var learning = LearningProgress()
        var record = RankedRecord()
        #expect(Campaign.isOpen(chapters[0], learning, record))
        #expect(!Campaign.isOpen(chapters[1], learning, record))

        let lesson = try #require(Campaign.lesson(of: chapters[0]))
        learning.finish(LearningProgress.key(learn: lesson))
        learning.finish(LearningProgress.key(stop: lesson))
        for puzzle in Campaign.puzzles(of: chapters[0]) { learning.finish(LearningProgress.key(puzzle)) }
        #expect(!Campaign.isComplete(chapters[0], learning, record))

        // Losing the game does not pass the chapter, but a draw does.
        _ = record.finish(RankedMatch(chapter: chapters[0].id), against: .first, score: .loss)
        #expect(!Campaign.isComplete(chapters[0], learning, record))
        _ = record.finish(RankedMatch(chapter: chapters[0].id), against: .first, score: .draw)
        #expect(Campaign.isComplete(chapters[0], learning, record))
        #expect(Campaign.isOpen(chapters[1], learning, record))
        #expect(!Campaign.isOpen(chapters[2], learning, record))
        #expect(!Campaign.isComplete(chapters[0], LearningProgress(), record))
    }

    // MARK: Rating

    @Test func strongerOpponentsAreWorthMore() {
        let gains = Difficulty.allCases.map {
            Rating.change(700, against: $0.rating, score: .win, gamesPlayed: 40)
        }
        #expect(gains == gains.sorted() && gains[0] < gains[1] && gains[1] < gains[2])
        #expect(Rating.change(700, against: 700, score: .win, gamesPlayed: 40) == 25)
        #expect(Rating.change(700, against: 700, score: .draw, gamesPlayed: 40) == 0)
        #expect(Rating.change(700, against: 700, score: .loss, gamesPlayed: 40) == -25)
        #expect(Rating.change(300, against: 400, score: .win, gamesPlayed: 0) == 64)
        #expect(Rating.change(300, against: 400, score: .loss, gamesPlayed: 0) == -36)
    }

    @Test func ratingStaysInBounds() {
        var record = RankedRecord()
        for _ in 0..<50 { _ = record.finish(RankedMatch(), against: .first, score: .loss) }
        #expect(record.rating == Rating.lowest)
        #expect(record.rank == .newcomer)
        // Even an easy win is worth something.
        #expect(Rating.change(2900, against: 400, score: .win, gamesPlayed: 90) == 1)
    }

    @Test func ranksRiseWithTheRatingAndAreKept() {
        #expect(Rank(rating: 0) == .newcomer && Rank(rating: 499) == .newcomer)
        for rank in Rank.allCases {
            #expect(Rank(rating: rank.minimumRating) == rank)
            if let next = rank.next { #expect(next.minimumRating > rank.minimumRating) }
        }
        var record = RankedRecord()
        var earned: [Rank] = []
        for _ in 0..<8 {
            if let rank = record.finish(RankedMatch(), against: .second, score: .win)?.newRank { earned.append(rank) }
        }
        #expect(earned == [.learner, .challenger])
        for _ in 0..<12 { _ = record.finish(RankedMatch(), against: .first, score: .loss) }
        #expect(record.rating < Rank.learner.minimumRating)
        #expect(record.rank == .challenger)
    }

    /// Players of different skill should end up near their own strength, whatever
    /// their luck, when they keep playing the fairest opponent.
    @Test(arguments: [450, 900, 1400, 2000])
    func ratingFindsAPlayersStrength(_ skill: Int) {
        var total = 0
        for seed in 0..<40 {
            var random = Seeded(state: UInt64(seed * 97 + skill))
            var record = RankedRecord()
            for _ in 0..<60 {
                let level = Rating.fairLevel(for: record.rating)
                let wins = Double.random(in: 0..<1, using: &random) < Rating.expectedScore(skill, against: level.rating)
                _ = record.finish(RankedMatch(), against: level, score: wins ? .win : .loss)
            }
            total += record.rating
        }
        #expect(abs(total / 40 - skill) < 120, "Average rating \(total / 40)")
    }

    @Test func aGameCountsOnlyOnce() {
        var record = RankedRecord()
        let match = RankedMatch()
        #expect(record.finish(match, against: .first, score: .win) != nil)
        let after = record
        #expect(record.finish(match, against: .first, score: .win) == nil)
        #expect(record == after)
        #expect(record.gamesPlayed == 1 && record.nextSide == .second)
    }

    @Test func outcomesAreScoredForThePlayer() {
        #expect(MatchScore(.win(.first, .checkmate), for: .first) == .win)
        #expect(MatchScore(.win(.first, .resignation), for: .second) == .loss)
        #expect(MatchScore(.draw(.stalemate), for: .second) == .draw)
    }

    // MARK: Saving

    @Test func standingAndRankedGamesAreKept() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("campaign.json")
        #expect(try CampaignProgress.load(from: file) == nil)
        var progress = CampaignProgress()
        _ = progress[.chess].finish(RankedMatch(chapter: "chess-chapter-1"), against: .first, score: .win)
        try progress.save(to: file)
        let loaded = try #require(try CampaignProgress.load(from: file))
        #expect(loaded == progress)
        #expect(loaded[.chess].passed == ["chess-chapter-1"])
        // The two games are rated separately.
        #expect(loaded[.checkers] == RankedRecord())

        let store = GameStore(directory: folder)
        var saved = Game<CheckersPosition>().saved
        saved.ranked = RankedMatch(chapter: "checkers-chapter-1")
        try store.save(saved, as: "ranked")
        #expect(try store.load("ranked")?.ranked == saved.ranked)
    }
}
