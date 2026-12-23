import GameCore

/// The words the app uses for games, players, pieces, and results.
extension GameKind {
    var title: String {
        switch self {
        case .chess: String(localized: "Chess")
        case .checkers: String(localized: "Checkers")
        }
    }

    func name(of side: Side) -> String {
        switch (self, side) {
        case (.chess, .first): String(localized: "White")
        case (.chess, .second): String(localized: "Black")
        case (.checkers, .first): String(localized: "Dark")
        case (.checkers, .second): String(localized: "Light")
        }
    }

    func describe(_ piece: BoardPiece) -> String {
        String(localized: "\(name(of: piece.side)) \(piece.shape.title)")
    }
}

extension PieceShape {
    var title: String {
        switch self {
        case .pawn: String(localized: "pawn")
        case .knight: String(localized: "knight")
        case .bishop: String(localized: "bishop")
        case .rook: String(localized: "rook")
        case .queen: String(localized: "queen")
        case .king: String(localized: "king")
        case .checker: String(localized: "piece")
        case .crownedChecker: String(localized: "king")
        }
    }
}

extension GameOutcome {
    func title(in kind: GameKind) -> String {
        switch self {
        case .win(let side, _): String(localized: "\(kind.name(of: side)) wins")
        case .draw: String(localized: "Draw")
        }
    }

    func reason(in kind: GameKind) -> String {
        switch self {
        case .win(_, .checkmate):
            String(localized: "Checkmate")
        case .win(let side, .noLegalMoves):
            String(localized: "\(kind.name(of: side.opponent)) has no moves left")
        case .win(let side, .resignation):
            String(localized: "\(kind.name(of: side.opponent)) resigned")
        case .draw(.stalemate):
            String(localized: "Stalemate: no legal move, but no check")
        case .draw(.repetition):
            String(localized: "The same position came up three times")
        case .draw(.fiftyMoveRule):
            String(localized: "50 moves each without a capture or pawn move")
        case .draw(.fortyMoveRule):
            String(localized: "40 moves each without a capture or an advance by a regular piece")
        case .draw(.insufficientMaterial):
            String(localized: "Neither side has enough pieces to checkmate")
        }
    }
}
