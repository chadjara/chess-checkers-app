import GameCore
import Testing

private typealias CheckersGame = Game<CheckersPosition>

private func square(_ number: Int) -> CheckersSquare { CheckersSquare(number)! }

@Suite struct CheckersMoveCountTests {
    @Test(arguments: [
        (1, 7), (2, 49), (3, 302), (4, 1_469), (5, 7_361), (6, 36_768), (7, 179_740), (8, 845_931),
    ])
    func startingPosition(depth: Int, expected: Int) {
        #expect(perft(CheckersPosition.initial, depth: depth) == expected)
    }
}

@Suite struct CheckersBoardTests {
    @Test func startingPosition() {
        let start = CheckersPosition.initial
        #expect(start.sideToMove == .dark)
        for number in 1...32 {
            let expected: CheckersPiece? = switch number {
            case ...12: CheckersPiece(side: .dark, isKing: false)
            case 21...: CheckersPiece(side: .light, isKing: false)
            default: nil
            }
            #expect(start[square(number)] == expected)
        }
    }

    @Test func squaresMapToTheBoard() {
        // Each player has a playable square in the near left corner.
        #expect(square(4).point == BoardPoint(file: 0, rank: 0))
        #expect(square(29).point == BoardPoint(file: 7, rank: 7))
        for number in 1...32 {
            #expect(CheckersSquare(square(number).point) == square(number))
        }
        #expect(CheckersSquare(BoardPoint(file: 1, rank: 0)) == nil)
        #expect(CheckersSquare(0) == nil)
        #expect(CheckersSquare(33) == nil)
    }
}

@Suite struct CheckersMoveTests {
    @Test func capturesAreMandatory() throws {
        #expect(try CheckersGame("B:W15:B1,11").legalTexts == ["11x18"])
    }

    @Test func multiJumpsMustBeCompleted() throws {
        var game = try CheckersGame("B:W15,22,32:B11")
        #expect(game.legalTexts == ["11x18x25"])
        #expect(throws: GameError.illegalMove("11x18")) { try game.play("11x18") }
        try game.play("11x18x25")
        #expect(game.position.notation == "W:W32:B25")
    }

    @Test func playerMayChooseAnyJump() throws {
        // The shorter jump is allowed even though a double jump exists.
        #expect(try CheckersGame("B:W15,16,22:B11").legalTexts == ["11x18x25", "11x20"])
        // A jump that branches offers each route.
        #expect(try CheckersGame("B:W15,22,23:B11").legalTexts == ["11x18x25", "11x18x27"])
    }

    @Test func regularPiecesOnlyGoForward() throws {
        #expect(try CheckersGame("B:W10:B15").legalTexts == ["15-18", "15-19"])
        #expect(try CheckersGame("W:W15:B18").legalTexts == ["15-10", "15-11"])
    }

    @Test func kingsMoveAndJumpBothWays() throws {
        #expect(try CheckersGame("B:W32:BK15").legalTexts == ["15-10", "15-11", "15-18", "15-19"])
        #expect(try CheckersGame("B:W10:BK15").legalTexts == ["15x6"])
    }

    @Test func movingToTheKingRowCrowns() throws {
        let dark = try CheckersGame("B:WK1:B26", playing: "26-31")
        #expect(dark.position[square(31)] == CheckersPiece(side: .dark, isKing: true))
        let light = try CheckersGame("W:W6:BK32", playing: "6-1")
        #expect(light.position[square(1)] == CheckersPiece(side: .light, isKing: true))
    }

    @Test func crowningEndsAJump() throws {
        var game = try CheckersGame("B:W26,27:B22")
        #expect(game.legalTexts == ["22x31"])
        try game.play("22x31")
        #expect(game.position.sideToMove == .light)
        #expect(game.position[square(31)]?.isKing == true)
        // A piece that is already a king carries on.
        #expect(try CheckersGame("B:W26,27:BK22").legalTexts == ["22x31x24"])
    }

    @Test func aKingCanJumpInACircle() throws {
        var game = try CheckersGame("B:W18,19,26,27:BK15")
        #expect(game.legalTexts == ["15x24x31x22x15", "15x22x31x24x15"])
        try game.play("15x24x31x22x15")
        #expect(game.position.notation == "W:W:BK15")
        #expect(game.moves[0].captured.map(\.number) == [19, 27, 26, 18])
    }
}

@Suite struct CheckersResultTests {
    @Test func losingEveryPieceLoses() throws {
        let game = try CheckersGame("B:W15:B11", playing: "11x18")
        #expect(game.outcome == .win(.dark, .noLegalMoves))
    }

    @Test func beingBlockedLoses() throws {
        let game = try CheckersGame("B:W5:B1,9", playing: "9-14")
        #expect(game.outcome == .win(.dark, .noLegalMoves))
    }

    @Test func repetitionDraws() throws {
        var game = try CheckersGame("B:WK32:BK1")
        try game.play("1-5 32-28 5-1 28-32 1-5 32-28 5-1")
        #expect(game.outcome == nil)
        try game.play("28-32")
        #expect(game.outcome == .draw(.repetition))
    }

    @Test func fortyQuietMovesEachDraws() throws {
        let start = "B:WK32:BK1,13:H78"
        #expect(try CheckersGame(start, playing: "1-5").outcome == nil)
        #expect(try CheckersGame(start, playing: "1-5 32-28").outcome == .draw(.fortyMoveRule))
        // Advancing a regular piece restarts the count.
        let advanced = try CheckersGame(start, playing: "13-17")
        #expect(advanced.position.quietMoves == 0)
        #expect(try CheckersGame(start, playing: "13-17 32-28").outcome == nil)
    }

    @Test func quietCountResetsOnCapture() throws {
        let game = try CheckersGame("B:W10,32:BK15:H79", playing: "15x6")
        #expect(game.position.quietMoves == 0)
        #expect(game.outcome == nil)
    }

    @Test func winningBeatsTheFortyMoveRule() throws {
        let game = try CheckersGame("B:W5:B1,K14:H79", playing: "14-18")
        #expect(game.outcome == .win(.dark, .noLegalMoves))
    }
}

@Suite struct CheckersNotationTests {
    @Test(arguments: [
        "", "B:W1", "X:W32:B1", "B:B1:W32",
        "B:W33:B1", "B:W32,32:B1", "B:W5:B5",
        "B:W1:B5",  // a regular Light piece on its king row
        "B:W32:B1:H-1", "B:W32:B1:7", "B:W32,:B1",
    ])
    func rejectsBadPositions(text: String) {
        #expect(throws: PositionError.self) { try CheckersPosition(notation: text) }
    }

    @Test(arguments: ["", "11", "11-15-18", "11-33", "1-32", "11x15", "11-18", "11x"])
    func rejectsBadMoves(text: String) {
        #expect(CheckersMove(notation: text) == nil)
    }
}
