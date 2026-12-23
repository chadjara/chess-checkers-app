import Foundation
import GameCore
import Testing

@Suite struct SaveAndResumeTests {
    /// Runs `body` with a store in a new folder that is removed afterwards.
    private func withStore(_ body: (GameStore) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("GameCoreTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try body(GameStore(directory: folder))
    }

    private func roundTrip<Position: GamePosition>(_ game: Game<Position>) throws -> Game<Position> {
        var result: Game<Position>?
        try withStore { store in
            try store.save(game.saved, as: "current")
            result = try Game(restoring: #require(try store.load("current")))
        }
        return try #require(result)
    }

    @Test func chessResumesWhereItStopped() throws {
        var game = Game<ChessPosition>()
        try game.play("e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 e1g1")
        var resumed = try roundTrip(game)
        #expect(resumed.positions == game.positions)
        #expect(resumed.moves == game.moves)
        #expect(resumed.outcome == nil)
        resumed.undo()
        game.undo()
        #expect(resumed.position == game.position)
    }

    @Test func checkersResumesWhereItStopped() throws {
        let game = try Game<CheckersPosition>("B:W15,22,K30:B11,K1:H12", playing: "11x18x25 30x21")
        let resumed = try roundTrip(game)
        #expect(resumed.positions == game.positions)
        #expect(resumed.moves == game.moves)
    }

    @Test func drawCountsSurviveResuming() throws {
        var chess = Game<ChessPosition>()
        try chess.play("g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1")
        var resumedChess = try roundTrip(chess)
        try resumedChess.play("f6g8")
        #expect(resumedChess.outcome == .draw(.repetition))

        let checkers = try Game<CheckersPosition>("B:WK32:BK1:H78", playing: "1-5")
        var resumedCheckers = try roundTrip(checkers)
        try resumedCheckers.play("32-28")
        #expect(resumedCheckers.outcome == .draw(.fortyMoveRule))
    }

    @Test func finishedGamesStayFinished() throws {
        var mate = Game<ChessPosition>()
        try mate.play("f2f3 e7e5 g2g4 d8h4")
        #expect(try roundTrip(mate).outcome == .win(.black, .checkmate))

        var resigned = Game<CheckersPosition>()
        try resigned.play("11-15")
        try resigned.resign(.light)
        #expect(try roundTrip(resigned).outcome == .win(.dark, .resignation))
    }

    @Test func storeReplacesDeletesAndReportsMissing() throws {
        try withStore { store in
            #expect(try store.load("chess") == nil)
            var game = Game<ChessPosition>()
            try store.save(game.saved, as: "chess")
            try game.play("d2d4")
            try store.save(game.saved, as: "chess")
            #expect(try store.load("chess")?.moves == ["d2d4"])
            #expect(try store.load("checkers") == nil)
            try store.delete("chess")
            #expect(try store.load("chess") == nil)
            try store.delete("chess")
        }
    }

    @Test func damagedSavesAreRefused() throws {
        var saved = Game<ChessPosition>().saved
        saved.moves = ["e2e4", "e2e4"]
        #expect(throws: GameError.illegalMove("e2e4")) { try Game<ChessPosition>(restoring: saved) }
        #expect(throws: GameError.wrongGame(.chess)) { try Game<CheckersPosition>(restoring: saved) }
        saved.version = 99
        #expect(throws: GameError.unsupportedVersion(99)) { try Game<ChessPosition>(restoring: saved) }

        try withStore { store in
            try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
            try Data("{\"version\":1,".utf8)
                .write(to: store.directory.appendingPathComponent("chess.json"))
            #expect(throws: (any Error).self) { try store.load("chess") }
        }
    }

    /// Guards against format changes that would break players' existing saves.
    @Test func versionOneFormatStillLoads() throws {
        let json = """
            {"kind":"checkers","moves":["11-15"],"resignedBy":"second",\
            "start":"B:W21,22,23,24,25,26,27,28,29,30,31,32:B1,2,3,4,5,6,7,8,9,10,11,12","version":1}
            """
        let saved = try JSONDecoder().decode(SavedGame.self, from: Data(json.utf8))
        let game = try Game<CheckersPosition>(restoring: saved)
        #expect(game.start == .initial)
        #expect(game.outcome == .win(.dark, .resignation))
    }
}
