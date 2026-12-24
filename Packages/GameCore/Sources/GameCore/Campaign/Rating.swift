import Foundation

/// A title earned with a rating.
public enum Rank: Int, CaseIterable, Codable, Sendable {
    case newcomer, learner, challenger, tactician, strategist, champion, grandChampion

    /// The rating that earns this rank.
    public var minimumRating: Int {
        switch self {
        case .newcomer: 0
        case .learner: 500
        case .challenger: 800
        case .tactician: 1100
        case .strategist: 1500
        case .champion: 1900
        case .grandChampion: 2200
        }
    }

    public var next: Rank? { Rank(rawValue: rawValue + 1) }

    public init(rating: Int) {
        self = Rank.allCases.last { $0.minimumRating <= rating } ?? .newcomer
    }
}

/// A rating that follows results: beating a stronger opponent earns more, and
/// losing to a weaker one costs more. It uses the well-known Elo formula, but the
/// numbers only compare players of this app with its own computer levels.
public enum Rating {
    public static let start = 300
    public static let lowest = 100

    /// The first games move the rating faster, so it finds its place sooner.
    static let settlingGames = 30

    /// The share of points a player should score against an opponent, from 0 to 1.
    public static func expectedScore(_ rating: Int, against opponent: Int) -> Double {
        1 / (1 + pow(10, Double(opponent - rating) / 400))
    }

    public static func change(_ rating: Int, against opponent: Int, score: MatchScore, gamesPlayed: Int) -> Int {
        let step = gamesPlayed < settlingGames ? 100.0 : 50.0
        let change = Int((step * (score.points - expectedScore(rating, against: opponent))).rounded())
        return switch score {
        case .win: max(change, 1)
        case .draw: max(change, lowest - rating)
        case .loss: max(min(change, -1), lowest - rating)
        }
    }

    /// The level whose rating is closest, which makes the fairest match.
    public static func fairLevel(for rating: Int) -> Difficulty {
        Difficulty.allCases.min { abs($0.rating - rating) < abs($1.rating - rating) } ?? .first
    }
}

public enum MatchScore: String, Codable, Sendable {
    case win, draw, loss

    public var points: Double {
        switch self {
        case .win: 1
        case .draw: 0.5
        case .loss: 0
        }
    }

    public init(_ outcome: GameOutcome, for side: Side) {
        self = switch outcome {
        case .win(let winner, _): winner == side ? .win : .loss
        case .draw: .draw
        }
    }
}

extension Difficulty {
    /// How strong this level counts as in ranked games. The gaps follow how the
    /// levels did in matches against each other.
    public var rating: Int {
        switch self {
        case .first: 400
        case .second: 700
        case .third: 1150
        case .fourth: 1700
        case .fifth: 2300
        }
    }
}
