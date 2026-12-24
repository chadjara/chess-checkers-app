import Foundation
import Testing

@testable import GameCore

/// A repeatable source of randomness.
struct Seeded: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state.mixed(with: 0x9E37_79B9_7F4A_7C15)
        return state
    }
}

struct EngineTests {
    @Test(arguments: [
        ("6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1", "d1d8"),
        ("r3r2k/1b4pp/8/6N1/2Q5/7P/5PPK/8 w - - 0 1", "g5f7"),
        ("7k/8/8/3q4/4P3/8/8/K7 w - - 0 1", "e4d5"),
    ])
    func findsStrongChessMoves(fen: String, move: String) throws {
        let position = try ChessPosition(notation: fen)
        let result = try #require(Search().bestMove(in: position, limits: SearchLimits(depth: 7)))
        #expect(result.move.notation == move)
    }

    @Test func findsAWinningCheckersShot() throws {
        let position = try CheckersPosition(notation: "W:W13,20,21,25,29,30,32:B1,6,7,10,11,14,24")
        let result = try #require(Search().bestMove(in: position, limits: SearchLimits(depth: 9)))
        #expect(result.move.notation == "32-27")
    }

    /// The fast move lists used by the engine must match the rules exactly.
    @Test func engineMovesMatchTheRules() throws {
        func check<Position: EnginePosition>(_: Position.Type) throws {
            var random = Seeded(state: 11)
            for _ in 0..<40 {
                var game = Game<Position>()
                while !game.isOver, game.moves.count < 120 {
                    let position = game.position
                    let moves = position.engineMoves(noisyOnly: false).filter { position.playing($0) != nil }
                    #expect(Set(moves) == Set(position.legalMoves()))
                    let noisy = position.engineMoves(noisyOnly: true).filter { position.playing($0) != nil }
                    #expect(Set(noisy) == Set(moves.filter(position.isNoisy)))
                    try game.play(#require(game.legalMoves.randomElement(using: &random)))
                }
            }
        }
        try check(ChessPosition.self)
        try check(CheckersPosition.self)
    }

    /// A position must be worth the same to either player when colors swap.
    @Test func judgingIsFair() throws {
        let white = try ChessPosition(notation: "r1bqkb1r/pp3ppp/2n2n2/2pp4/3P4/2N1PN2/PP3PPP/R1BQKB1R w KQkq - 0 7")
        let black = try ChessPosition(notation: "r1bqkb1r/pp3ppp/2n1pn2/3p4/2PP4/2N2N2/PP3PPP/R1BQKB1R b KQkq - 0 7")
        #expect(white.evaluation == black.evaluation)
        let dark = try CheckersPosition(notation: "B:W18,22,K30:B6,10,14")
        let light = try CheckersPosition(notation: "W:W27,23,19:B15,11,K3")
        #expect(dark.evaluation == light.evaluation)
    }

    @Test func avoidsRepeatingWhenWinning() throws {
        var game = Game(start: try ChessPosition(notation: "7k/8/8/8/8/8/8/KQ6 w - - 0 1"))
        for move in ["b1b2", "h8g8", "b2b1", "g8h8", "b1b2", "h8g8"] {
            try game.play(#require(ChessMove(notation: move)))
        }
        // Going back to b1 would repeat the position a third time and draw.
        var random = Seeded(state: 1)
        let move = ComputerPlayer(level: .fourth).chooseMove(in: game, using: &random)
        #expect(move?.notation != "b2b1")
    }

    /// With no limits, this search would run for hours if it ignored being cancelled.
    @Test(.timeLimit(.minutes(1)))
    func thinkingCanBeCancelled() async {
        let search = Task.detached { Search().bestMove(in: ChessPosition.initial, limits: SearchLimits()) }
        try? await Task.sleep(for: .milliseconds(100))
        search.cancel()
        _ = await search.value
        let player = Task { await ComputerPlayer(level: .fifth).move(in: Game<ChessPosition>()) }
        player.cancel()
        #expect(await player.value == nil)
    }

    @Test(arguments: Difficulty.allCases)
    func everyLevelPlaysLegally(level: Difficulty) async throws {
        func check<Position: EnginePosition>(_: Position.Type) async throws {
            var game = Game<Position>()
            for _ in 0..<(level == .fifth ? 1 : 12) where !game.isOver {
                try game.play(#require(await ComputerPlayer(level: level).move(in: game)))
            }
        }
        try await check(ChessPosition.self)
        try await check(CheckersPosition.self)
    }

    /// A stronger level should win most games against the level below it.
    @Test(arguments: [Difficulty.second, .third, .fourth])
    func eachLevelIsStrongerThanTheLast(level: Difficulty) throws {
        func points<Position: EnginePosition>(_: Position.Type) throws -> Double {
            let weaker = try #require(Difficulty(rawValue: level.rawValue - 1))
            var points = 0.0
            for number in 0..<12 {
                var random = Seeded(state: UInt64(number * 31 + level.rawValue))
                let side: Side = number.isMultiple(of: 2) ? .first : .second
                var game = Game<Position>()
                while !game.isOver, game.moves.count < 200 {
                    let player = game.position.sideToMove == side ? level : weaker
                    let move = ComputerPlayer(level: player).chooseMove(in: game, using: &random)
                    try game.play(#require(move))
                }
                switch game.outcome {
                case .win(side, _): points += 1
                case .win: break
                default: points += 0.5
                }
            }
            return points
        }
        #expect(try points(ChessPosition.self) >= 8)
        #expect(try points(CheckersPosition.self) >= 8)
    }

    @Test func savesRememberTheComputer() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = GameStore(directory: folder)
        var saved = Game<ChessPosition>().saved
        saved.opponent = ComputerOpponent(level: .third, side: .black)
        try store.save(saved, as: "game")
        #expect(try store.load("game")?.opponent == ComputerOpponent(level: .third, side: .black))
        // Saves from before computer games existed still load.
        let old = #"{"version":1,"kind":"chess","start":"\#(ChessPosition.initial.notation)","moves":["e2e4"]}"#
        let decoded = try JSONDecoder().decode(SavedGame.self, from: Data(old.utf8))
        #expect(decoded.opponent == nil)
        #expect(try Game<ChessPosition>(restoring: decoded).moves.count == 1)
    }
}

struct CoachTests {
    private func chess(_ fen: String, _ move: String, score: Int = 0) throws -> String {
        let position = try ChessPosition(notation: fen)
        let move = try #require(position.legalMoves().first { $0.notation == move })
        return Coach.explanation(of: move, in: position, score: score)
    }

    private func checkers(_ text: String, _ move: String) throws -> String {
        let position = try CheckersPosition(notation: text)
        let move = try #require(position.legalMoves().first { $0.notation == move })
        return Coach.explanation(of: move, in: position, score: 0)
    }

    @Test func explainsChessMoves() throws {
        #expect(try chess("6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1", "d1d8") == "This is checkmate.")
        #expect(try chess("7k/8/8/3q4/4P3/8/8/K7 w - - 0 1", "e4d5").contains("takes the queen, and nothing can take back"))
        #expect(try chess("r3k3/8/8/3N4/8/8/8/4K3 w - - 0 1", "d5c7").contains("attacks the king and the rook at the same time"))
        #expect(try chess("4k3/8/8/3p4/8/2N5/8/4K2R w K - 0 1", "e1g1").hasPrefix("Castling"))
        #expect(try chess("4k3/8/8/8/3r4/8/4N3/4K3 w - - 0 1", "e2d4").contains("rook"))
    }

    @Test func protectingIsCheckedOnTheBoard() throws {
        // The bishop attacks the undefended knight, and the pawn move guards it.
        let text = try chess("4k3/8/8/6b1/8/4N3/8/4K3 w - - 0 1", "e1f2")
        #expect(text.contains("This protects your knight."))
    }

    @Test func explainsCheckersMoves() throws {
        let shot = try checkers("W:W13,20,21,25,29,30,32:B1,6,7,10,11,14,24", "32-27")
        #expect(shot.contains("nothing") == false)
        let crown = try checkers("B:W20:B25,1", "25-30")
        #expect(crown.contains("crowns your piece"))
        let win = try checkers("B:W19:B15,1", "15x24")
        #expect(win.contains("no moves left") || win.contains("wins the game"))
    }

    @Test func saysSomethingGeneralWhenNothingStandsOut() throws {
        #expect(try chess("4k3/8/8/8/8/8/P7/4K3 w - - 0 1", "e1d1") == Coach.generalReason)
    }

    @Test func hintsAreLegalAndExplained() async throws {
        let hint = try #require(await Coach.hint(for: Game<ChessPosition>(), limits: SearchLimits(depth: 3)))
        #expect(ChessPosition.initial.legalMoves().contains(hint.move))
        #expect(!hint.explanation.isEmpty)
        var over = Game<CheckersPosition>()
        try over.resign(.dark)
        #expect(await Coach.hint(for: over) == nil)
    }

    @Test func movesAreNamedInPlainWords() throws {
        func name<Position: GamePosition>(_ position: Position, _ move: String) throws -> String {
            position.plainText(for: try #require(position.legalMoves().first { $0.notation == move }))
        }
        #expect(try name(ChessPosition.initial, "g1f3") == "Knight to f3")
        let castling = try ChessPosition(notation: "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
        #expect(try name(castling, "e1g1") == "Castle king-side")
        #expect(try name(castling, "e1c1") == "Castle queen-side")
        #expect(try name(castling, "h1h8") == "Rook takes on h8")
        let pawns = try ChessPosition(notation: "1n2k3/P7/8/3pP3/8/8/8/4K3 w - d6 0 1")
        #expect(try name(pawns, "e5d6") == "Pawn takes on d6")
        #expect(try name(pawns, "a7b8q") == "Pawn takes on b8 and becomes a queen")
        #expect(try name(CheckersPosition.initial, "11-15") == "11 to 15")
        #expect(try name(CheckersPosition(notation: "B:W15:B11"), "11x18") == "11 jumps to 18")
    }

    @Test func pointsOutWhatAMoveAllows() throws {
        let position = try ChessPosition(notation: "rnbqkbnr/pppp1ppp/8/4p3/8/5P2/PPPPP1PP/RNBQKBNR w KQkq - 0 2")
        let move = try #require(ChessMove(notation: "g2g4"))
        let drawback = try #require(position.drawback(of: move))
        #expect(drawback.explanation == "That allows queen to h4, which is checkmate.")
        #expect(drawback.reply?.notation == "d8h4")
    }
}
