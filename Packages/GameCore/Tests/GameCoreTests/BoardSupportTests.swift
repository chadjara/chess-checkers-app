import GameCore
import Testing

private func chess(_ name: String) -> BoardPoint { ChessSquare(name)!.point }
private func checkers(_ number: Int) -> BoardPoint { CheckersSquare(number)!.point }

@Suite struct MoveSelectionTests {
    @Test func twoTapsMakeAMove() {
        let moves = ChessPosition.initial.legalMoves()
        var selection = MoveSelection<ChessMove>()
        #expect(selection.targets(in: moves).isEmpty)
        #expect(selection.tap(chess("e2"), in: moves) == .selected)
        #expect(selection.targets(in: moves) == [chess("e3"), chess("e4")])
        #expect(selection.tap(chess("e4"), in: moves) == .play(ChessMove(notation: "e2e4")!))
        #expect(selection.isEmpty)
    }

    @Test func tappingElsewhereChangesOrClearsTheSelection() {
        let moves = ChessPosition.initial.legalMoves()
        var selection = MoveSelection<ChessMove>()
        #expect(selection.tap(chess("a1"), in: moves) == .cleared)  // blocked rook
        #expect(selection.tap(chess("e2"), in: moves) == .selected)
        #expect(selection.tap(chess("g1"), in: moves) == .selected)
        #expect(selection.path == [chess("g1")])
        #expect(selection.tap(chess("g1"), in: moves) == .cleared)
        #expect(selection.tap(chess("g1"), in: moves) == .selected)
        #expect(selection.tap(chess("e5"), in: moves) == .cleared)
    }

    @Test func promotionAsksForAPiece() throws {
        let moves = try ChessPosition(notation: "8/P6k/8/8/8/8/8/K7 w - - 0 1").legalMoves()
        var selection = MoveSelection<ChessMove>()
        _ = selection.tap(chess("a7"), in: moves)
        guard case .choose(let choices) = selection.tap(chess("a8"), in: moves) else {
            Issue.record("Expected a choice")
            return
        }
        #expect(Set(choices.map(\.promotion)) == [.queen, .rook, .bishop, .knight])
    }

    @Test func aSingleRouteFinishesFromEitherSquare() throws {
        let moves = try CheckersPosition(notation: "B:W15,22:B11").legalMoves()
        for target in [18, 25] {
            var selection = MoveSelection<CheckersMove>()
            _ = selection.tap(checkers(11), in: moves)
            #expect(selection.targets(in: moves) == [checkers(18), checkers(25)])
            #expect(selection.tap(checkers(target), in: moves) == .play(moves[0]))
        }
    }

    @Test func aBranchingJumpAsksForTheNextSquare() throws {
        let moves = try CheckersPosition(notation: "B:W15,22,23:B11").legalMoves()
        var selection = MoveSelection<CheckersMove>()
        _ = selection.tap(checkers(11), in: moves)
        #expect(selection.tap(checkers(18), in: moves) == .continues)
        #expect(selection.targets(in: moves) == [checkers(25), checkers(27)])
        #expect(selection.tap(checkers(27), in: moves) == .play(CheckersMove(notation: "11x18x27")!))
        // Stopping partway is allowed only by giving up the whole jump.
        _ = selection.tap(checkers(11), in: moves)
        _ = selection.tap(checkers(18), in: moves)
        #expect(selection.tap(checkers(1), in: moves) == .cleared)
    }

    @Test func circularRoutesAreChosenByTheirFirstStep() throws {
        let moves = try CheckersPosition(notation: "B:W18,19,26,27:BK15").legalMoves()
        var selection = MoveSelection<CheckersMove>()
        _ = selection.tap(checkers(15), in: moves)
        // Both routes pass 31 and end on 15, so neither square settles the move.
        #expect(selection.targets(in: moves) == [checkers(22), checkers(24)])
        #expect(selection.tap(checkers(24), in: moves)
            == .play(CheckersMove(notation: "15x24x31x22x15")!))
    }
}

@Suite struct PieceTrackerTests {
    @Test func castlingKeepsBothPieces() throws {
        var game = try Game<ChessPosition>("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
        var tracker = PieceTracker(game.position.layout)
        let king = tracker.piece(at: chess("e1"))?.id
        let rook = tracker.piece(at: chess("h1"))?.id
        try game.play("e1g1")
        tracker.sync(to: game.position.layout, from: chess("e1"), to: chess("g1"))
        #expect(tracker.piece(at: chess("g1"))?.id == king)
        #expect(tracker.piece(at: chess("f1"))?.id == rook)
    }

    @Test func capturingAndPromotingKeepsTheMover() throws {
        var game = try Game<ChessPosition>("1n5k/P7/8/8/8/8/8/K7 w - - 0 1")
        var tracker = PieceTracker(game.position.layout)
        let pawn = tracker.piece(at: chess("a7"))?.id
        try game.play("a7b8q")
        tracker.sync(to: game.position.layout, from: chess("a7"), to: chess("b8"))
        #expect(tracker.piece(at: chess("b8"))?.id == pawn)
        #expect(tracker.piece(at: chess("b8"))?.piece.shape == .queen)
        #expect(tracker.pieces.count == 3)
        game.undo()
        tracker.sync(to: game.position.layout, from: chess("b8"), to: chess("a7"))
        #expect(tracker.piece(at: chess("a7"))?.id == pawn)
        #expect(tracker.pieces.count == 4)
    }

    @Test func randomGamesStayInStep() throws {
        try follow(ChessPosition.self, games: 20)
        try follow(CheckersPosition.self, games: 60)
    }

    /// Plays random games, then undoes them, checking the pieces and the
    /// mover's identity at every step.
    private func follow<Position: GamePosition>(_: Position.Type, games: Int) throws {
        for seed in 0..<games {
            var random = SeededGenerator(state: UInt64(seed))
            var game = Game<Position>()
            var tracker = PieceTracker(game.position.layout)
            func check(from: BoardPoint, to: BoardPoint) {
                let id = tracker.piece(at: from)?.id
                tracker.sync(to: game.position.layout, from: from, to: to)
                #expect(tracker.piece(at: to)?.id == id)
                let shown = Dictionary(uniqueKeysWithValues: tracker.pieces.map { ($0.point, $0.piece) })
                #expect(shown == game.position.layout)
                #expect(Set(tracker.pieces.map(\.id)).count == tracker.pieces.count)
            }
            while let move = game.legalMoves.randomElement(using: &random), game.moves.count < 150 {
                try game.play(move)
                check(from: move.points[0], to: move.points[move.points.count - 1])
            }
            while let move = game.moves.last {
                game.undo()
                check(from: move.points[move.points.count - 1], to: move.points[0])
            }
        }
    }
}

@Suite struct BoardNamingTests {
    @Test func squareNames() {
        #expect(ChessPosition.name(of: BoardPoint(file: 4, rank: 3)) == "e4")
        #expect(CheckersPosition.name(of: BoardPoint(file: 0, rank: 0)) == "4")
        #expect(CheckersPosition.name(of: BoardPoint(file: 1, rank: 0)) == nil)
    }

    @Test func checkedKing() throws {
        #expect(ChessPosition.initial.checkedKing == nil)
        let game = try Game<ChessPosition>(start: .initial, playing: "e2e4 f7f6 d1h5")
        #expect(game.position.checkedKing == chess("e8"))
    }
}

@Suite struct GameRecordTests {
    @Test func chessMoveNames() throws {
        var game = Game<ChessPosition>()
        try game.play("e2e4 d7d5 e4d5 d8d5 b1c3 d5e5 f1e2 c8g4 d2d4 g4e2 g1e2 e5a5 e1g1")
        #expect(game.moveTexts == [
            "e4", "d5", "exd5", "Qxd5", "Nc3", "Qe5+", "Be2", "Bg4", "d4", "Bxe2", "Ngxe2", "Qa5", "O-O",
        ])
        let rooks = try Game<ChessPosition>("4k3/8/8/R7/8/8/8/R3K3 w Q - 0 1", playing: "a1a3")
        #expect(rooks.moveTexts == ["R1a3"])
        let mate = try Game<ChessPosition>("6k1/P4ppp/8/8/8/8/8/K7 w - - 0 1", playing: "a7a8q")
        #expect(mate.moveTexts == ["a8=Q#"])
    }

    @Test func capturesAreListedForEachSide() throws {
        var game = Game<ChessPosition>()
        try game.play("e2e4 d7d5 e4d5 d8d5 a2a3 a7a6")
        #expect(game.captures(by: .white) == [BoardPiece(shape: .pawn, side: .black)])
        #expect(game.captures(by: .black) == [BoardPiece(shape: .pawn, side: .white)])

        let passed = try Game<ChessPosition>(
            "4k3/3p4/8/4P3/8/8/8/4K3 b - - 0 1", playing: "d7d5 e5d6")
        #expect(passed.captures(by: .white).count == 1)

        let jumps = try Game<CheckersPosition>("B:W15,K22,32:B11", playing: "11x18x25")
        #expect(Set(jumps.captures(by: .dark).map(\.shape)) == [.checker, .crownedChecker])
        #expect(jumps.captures(by: .light).isEmpty)
    }
}
