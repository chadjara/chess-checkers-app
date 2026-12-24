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

extension Difficulty {
    var title: String {
        switch self {
        case .first: String(localized: "Beginner")
        case .second: String(localized: "Casual")
        case .third: String(localized: "Improving")
        case .fourth: String(localized: "Skilled")
        case .fifth: String(localized: "Challenging")
        }
    }

    var detail: String {
        switch self {
        case .first: String(localized: "Just learning. Often misses what you can do next.")
        case .second: String(localized: "Sees simple threats, but overlooks some.")
        case .third: String(localized: "Plays sensibly and makes a mistake now and then.")
        case .fourth: String(localized: "Plans a few moves ahead and rarely slips.")
        case .fifth: String(localized: "Plays its best. Takes up to three seconds a move.")
        }
    }
}

extension Puzzle.Difficulty {
    var title: String {
        switch self {
        case .easy: String(localized: "Easy")
        case .medium: String(localized: "Medium")
        case .hard: String(localized: "Hard")
        }
    }
}

extension GamePosition {
    /// A move in everyday words, such as "Knight to f3" or "11 to 15".
    func plainText(for move: Move) -> String {
        guard let start = move.points.first, let end = move.points.last,
              let piece = layout[start], let from = Self.name(of: start), let to = Self.name(of: end) else {
            return text(for: move)
        }
        switch Self.kind {
        case .checkers:
            return move.jumped.isEmpty
                ? String(localized: "\(from) to \(to)") : String(localized: "\(from) jumps to \(to)")
        case .chess:
            let name = piece.shape.title.capitalized
            if piece.shape == .king, abs(end.file - start.file) == 2 {
                return end.file > start.file
                    ? String(localized: "Castle king-side") : String(localized: "Castle queen-side")
            }
            let isCapture = layout[end] != nil || (piece.shape == .pawn && end.file != start.file)
            let text = isCapture ? String(localized: "\(name) takes on \(to)") : String(localized: "\(name) to \(to)")
            guard let made = applying(move).layout[end], made.shape != piece.shape else { return text }
            return String(localized: "\(text) and becomes a \(made.shape.title)")
        }
    }
}
