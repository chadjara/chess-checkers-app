import GameCore
import Testing

private typealias ChessGame = Game<ChessPosition>

private func square(_ name: String) -> ChessSquare { ChessSquare(name)! }

@Suite struct ChessMoveCountTests {
    @Test(arguments: [(1, 20), (2, 400), (3, 8_902), (4, 197_281)])
    func startingPosition(depth: Int, expected: Int) {
        #expect(perft(ChessPosition.initial, depth: depth) == expected)
    }

    /// Widely published positions chosen to stress castling, pins, en passant,
    /// promotion, and discovered check.
    @Test(arguments: [
        ("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", 3, 97_862),
        ("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", 4, 43_238),
        ("r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", 3, 9_467),
        ("rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", 3, 62_379),
    ])
    func trickyPositions(fen: String, depth: Int, expected: Int) throws {
        #expect(perft(try ChessPosition(notation: fen), depth: depth) == expected)
    }
}

@Suite struct ChessSpecialMoveTests {
    @Test func castlingMovesTheRookToo() throws {
        let open = "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"
        #expect(try ChessGame(open, playing: "e1g1").position.notation
            == "r3k2r/8/8/8/8/8/8/R4RK1 b kq - 1 1")
        #expect(try ChessGame(open, playing: "e1g1 e8c8").position.notation
            == "2kr3r/8/8/8/8/8/8/R4RK1 w - - 2 2")
        #expect(try ChessGame(open, playing: "e1c1").position.notation
            == "r3k2r/8/8/8/8/8/8/2KR3R b kq - 1 1")
    }

    @Test(arguments: [
        ("4k3/8/8/8/8/8/8/R3K2R w KQ - 0 1", true, true),
        ("4kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1", false, true),  // passes through f1
        ("4k1r1/8/8/8/8/8/8/R3K2R w KQ - 0 1", false, true),  // lands on g1
        ("3rk3/8/8/8/8/8/8/R3K2R w KQ - 0 1", true, false),  // passes through d1
        ("1r2k3/8/8/8/8/8/8/R3K2R w KQ - 0 1", true, true),  // b1 is only crossed by the rook
        ("4k3/8/8/8/8/8/4r3/R3K2R w KQ - 0 1", false, false),  // in check
        ("4k3/8/8/8/8/8/8/RN2K1NR w KQ - 0 1", false, false),  // blocked
        ("4k3/8/8/8/8/8/8/R3K2R w - - 0 1", false, false),  // rights already lost
    ])
    func castlingConditions(fen: String, kingside: Bool, queenside: Bool) throws {
        let moves = try ChessGame(fen).legalTexts
        #expect(moves.contains("e1g1") == kingside)
        #expect(moves.contains("e1c1") == queenside)
    }

    @Test func castlingRightsAreLostForGood() throws {
        let open = "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"
        let kingMoved = try ChessGame(open, playing: "e1e2 a8b8 e2e1 b8a8")
        #expect(kingMoved.position.castlingRights == .blackKingside)
        let rookCaptured = try ChessGame(open, playing: "h1h8")
        #expect(rookCaptured.position.castlingRights == [.whiteQueenside, .blackQueenside])
    }

    @Test func enPassantRemovesThePassedPawn() throws {
        var game = ChessGame()
        try game.play("e2e4 a7a6 e4e5 d7d5")
        #expect(game.legalTexts.contains("e5d6"))
        try game.play("e5d6")
        #expect(game.position[square("d5")] == nil)
        #expect(game.position[square("d6")] == ChessPiece(kind: .pawn, side: .white))
    }

    @Test func blackCanCaptureEnPassant() throws {
        var game = ChessGame()
        try game.play("a2a3 d7d5 a3a4 d5d4 e2e4 d4e3")
        #expect(game.position[square("e4")] == nil)
    }

    @Test func enPassantLastsOneMove() throws {
        var game = ChessGame()
        try game.play("e2e4 a7a6 e4e5 d7d5 h2h3 h7h6")
        #expect(!game.legalTexts.contains("e5d6"))
    }

    @Test func enPassantCannotExposeTheKing() throws {
        let game = try ChessGame("8/8/8/8/k2Pp2Q/8/8/3K4 b - d3 0 1")
        #expect(!game.legalTexts.contains("e4d3"))
        #expect(game.legalTexts.contains("e4e3"))
    }

    @Test func promotionOffersFourPieces() throws {
        let fen = "1n5k/P7/8/8/8/8/8/K7 w - - 0 1"
        let moves = try ChessGame(fen).legalTexts
        for target in ["a7a8", "a7b8"] {
            for piece in ["q", "r", "b", "n"] { #expect(moves.contains(target + piece)) }
            #expect(!moves.contains(target))
        }
        let promoted = try ChessGame(fen, playing: "a7b8n")
        #expect(promoted.position[square("b8")] == ChessPiece(kind: .knight, side: .white))
    }

    @Test func pinnedPiecesAndChecksLimitMoves() throws {
        // The knight on e2 is pinned to the king by the rook on e8.
        let pinned = try ChessGame("k3r3/8/8/8/8/8/4N3/4K3 w - - 0 1")
        #expect(!pinned.legalTexts.contains { $0.hasPrefix("e2") })
        // In double check only the king may move.
        let double = try ChessGame("k3r3/8/8/8/8/3n4/8/1Q2K3 w - - 0 1")
        #expect(double.legalTexts.allSatisfy { $0.hasPrefix("e1") })
        #expect(!double.legalTexts.isEmpty)
    }
}

@Suite struct ChessResultTests {
    @Test func checkmate() throws {
        var game = ChessGame()
        try game.play("f2f3 e7e5 g2g4 d8h4")
        #expect(game.outcome == .win(.black, .checkmate))
        #expect(game.legalMoves.isEmpty)
        #expect(throws: GameError.gameOver) { try game.play("e1f2") }
    }

    @Test func stalemate() throws {
        let game = try ChessGame("7k/8/6K1/8/8/8/5Q2/8 w - - 0 1", playing: "f2f7")
        #expect(game.outcome == .draw(.stalemate))
    }

    @Test func threefoldRepetition() throws {
        var game = ChessGame()
        try game.play("g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1")
        #expect(game.outcome == nil)
        try game.play("f6g8")
        #expect(game.outcome == .draw(.repetition))
    }

    @Test func repetitionNeedsTheSameCastlingRights() throws {
        var game = try ChessGame("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
        // The board matches the start for a third time, but the early rights differ.
        try game.play("h1g1 h8g8 g1h1 g8h8 h1g1 h8g8 g1h1 g8h8")
        #expect(game.outcome == nil)
        // This position, with the same rights, has now appeared three times.
        try game.play("h1g1 h8g8")
        #expect(game.outcome == .draw(.repetition))
    }

    @Test func repetitionCountsEnPassantOnlyWhenPossible() throws {
        var game = ChessGame()
        try game.play("e2e4")
        #expect(game.position.enPassantSquare == square("e3"))
        #expect(game.position.repetitionKey.enPassantSquare == nil)
        try game.play("a7a6 e4e5 d7d5")
        #expect(game.position.repetitionKey.enPassantSquare == square("d6"))
        let pinned = try ChessPosition(notation: "8/8/8/8/k2Pp2Q/8/8/3K4 b - d3 0 1")
        #expect(pinned.repetitionKey.enPassantSquare == nil)
    }

    @Test func fiftyMoveRule() throws {
        let fen = "4k3/8/8/8/8/8/4P3/R3K3 w - - 98 80"
        #expect(try ChessGame(fen, playing: "a1a2").outcome == nil)
        #expect(try ChessGame(fen, playing: "a1a2 e8e7").outcome == .draw(.fiftyMoveRule))
        #expect(try ChessGame(fen, playing: "e2e3 e8e7").outcome == nil)
    }

    @Test func fiftyMoveClockResetsOnCapture() throws {
        let game = try ChessGame("4k3/8/8/8/8/8/r7/R3K3 w - - 99 80", playing: "a1a2")
        #expect(game.position.halfmoveClock == 0)
        #expect(game.outcome == nil)
    }

    @Test func checkmateBeatsTheFiftyMoveRule() throws {
        let game = try ChessGame("6k1/8/6K1/8/8/8/8/R7 w - - 99 100", playing: "a1a8")
        #expect(game.outcome == .win(.white, .checkmate))
    }

    @Test(arguments: [
        ("8/8/4k3/8/8/4K3/8/8 w - - 0 1", true),
        ("8/8/4k3/8/8/4K3/8/6N1 w - - 0 1", true),
        ("8/8/4k3/8/8/4K3/8/6b1 w - - 0 1", true),  // black bishop, in check but still a draw
        ("8/8/4kb2/8/8/4K3/8/2B5 w - - 0 1", true),  // bishops on the same color
        ("8/8/4k3/5b2/8/4K3/8/2B5 w - - 0 1", false),  // bishops on opposite colors
        ("8/8/4k3/8/8/4K3/8/5NN1 w - - 0 1", false),
        ("8/8/4kn2/8/8/4K3/8/6N1 w - - 0 1", false),
        ("8/8/4k3/8/8/4K3/4P3/8 w - - 0 1", false),
        ("8/8/4k3/8/8/4K3/8/7R w - - 0 1", false),
    ])
    func insufficientMaterial(fen: String, isDraw: Bool) throws {
        #expect(try ChessGame(fen).outcome == (isDraw ? .draw(.insufficientMaterial) : nil))
    }

    @Test func capturingTheLastPieceDraws() throws {
        var game = try ChessGame("8/8/8/8/8/3k4/6r1/4K3 b - - 0 1", playing: "g2f2")
        #expect(game.outcome == nil)
        try game.play("e1f2")
        #expect(game.outcome == .draw(.insufficientMaterial))
    }
}

@Suite struct ChessNotationTests {
    @Test func startingPosition() {
        #expect(ChessPosition.initial.notation
            == "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1")
    }

    @Test(arguments: [
        "",
        "8/8/8/8/8/8/8/8 w - - 0 1",  // no kings
        "4k3/8/8/8/8/8/8/4K3 x - - 0 1",
        "4k3/8/8/8/8/8/8/4K3 w K - 0 1",  // castling without a rook
        "4k3/8/8/8/8/8/8/4K3 w - e6 0 1",  // no pawn to capture
        "4k2P/8/8/8/8/8/8/4K3 w - - 0 1",  // pawn on the last rank
        "4k3/8/8/8/8/8/4R3/4K3 w - - 0 1",  // Black is in check on White's turn
        "4k4/8/8/8/8/8/8/4K3 w - - 0 1",
        "4k3/8/8/8/8/8/8/4K3 w - - -1 1",
    ])
    func rejectsBadPositions(fen: String) {
        #expect(throws: PositionError.self) { try ChessPosition(notation: fen) }
    }

    @Test(arguments: ["", "e2", "e2e9", "i2e4", "e7e8k", "e7e8p", "e2e4e5"])
    func rejectsBadMoves(text: String) {
        #expect(ChessMove(notation: text) == nil)
    }

    @Test func rejectsIllegalMoves() {
        var game = ChessGame()
        #expect(throws: GameError.illegalMove("e2e5")) { try game.play("e2e5") }
        #expect(game.moves.isEmpty)
    }
}
