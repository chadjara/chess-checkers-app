import GameCore
import Testing

@Suite struct GameTests {
    @Test func undoReturnsToTheStart() throws {
        var game = Game<ChessPosition>()
        let undidNothing = game.undo()
        #expect(!undidNothing)
        try game.play("e2e4 d7d5 e4d5")
        let undidCapture = game.undo()
        #expect(undidCapture)
        #expect(game.position[ChessSquare("d5")!]?.side == .black)
        game.undo()
        game.undo()
        #expect(game.position == .initial)
        #expect(!game.canUndo)
    }

    @Test func undoReopensAFinishedGame() throws {
        var game = Game<ChessPosition>()
        try game.play("f2f3 e7e5 g2g4 d8h4")
        #expect(game.isOver)
        game.undo()
        #expect(!game.isOver)
        #expect(game.legalTexts.contains("d8h4"))
    }

    @Test func resigningEndsTheGameAndCanBeUndone() throws {
        var game = Game<CheckersPosition>()
        try game.play("11-15")
        try game.resign(.dark)
        #expect(game.outcome == .win(.light, .resignation))
        #expect(throws: GameError.gameOver) { try game.resign(.light) }
        #expect(throws: GameError.gameOver) { try game.play("22-18") }
        game.undo()
        #expect(game.outcome == nil)
        #expect(game.moves.count == 1)
    }

    @Test func restartKeepsTheStartingPosition() throws {
        var game = try Game<CheckersPosition>("B:W15,32:B11", playing: "11x18")
        game.restart()
        #expect(game.position.notation == "B:W15,32:B11")
        #expect(game.moves.isEmpty)
    }

    @Test func randomChessGamesStayConsistent() throws {
        try playRandomGames(of: ChessPosition.self, count: 40)
    }

    @Test func randomCheckersGamesStayConsistent() throws {
        try playRandomGames(of: CheckersPosition.self, count: 200)
    }

    /// Plays random legal moves, checking that text forms round-trip and that
    /// no move is listed twice.
    private func playRandomGames<Position: GamePosition>(of _: Position.Type, count: Int) throws {
        for seed in 0..<count {
            var random = SeededGenerator(state: UInt64(seed))
            var game = Game<Position>()
            while let move = game.legalMoves.randomElement(using: &random), game.moves.count < 300 {
                let moves = game.legalMoves
                #expect(Set(moves).count == moves.count)
                #expect(Position.Move(notation: move.notation) == move)
                try game.play(move)
                #expect(try Position(notation: game.position.notation) == game.position)
            }
            #expect(try Game<Position>(restoring: game.saved).outcome == game.outcome)
        }
    }
}
