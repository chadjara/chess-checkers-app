extension GamePosition {
    /// A move in everyday words, such as "Knight to f3" or "11 to 15".
    public func plainText(for move: Move) -> String {
        guard let start = move.points.first, let end = move.points.last,
              let piece = layout[start], let from = Self.name(of: start), let to = Self.name(of: end) else {
            return text(for: move)
        }
        switch Self.kind {
        case .checkers:
            return move.jumped.isEmpty ? "\(from) to \(to)" : "\(from) jumps to \(to)"
        case .chess:
            if piece.shape == .king, abs(end.file - start.file) == 2 {
                return end.file > start.file ? "Castle king-side" : "Castle queen-side"
            }
            let name = piece.shape.rawValue
            let isCapture = layout[end] != nil || (piece.shape == .pawn && end.file != start.file)
            let text = "\(name.prefix(1).uppercased())\(name.dropFirst()) \(isCapture ? "takes on" : "to") \(to)"
            guard let made = applying(move).layout[end], made.shape != piece.shape else { return text }
            return "\(text) and becomes a \(made.shape.rawValue)"
        }
    }

    /// The same words for the middle of a sentence.
    func plainPhrase(for move: Move) -> String {
        let text = plainText(for: move)
        return text.prefix(1).lowercased() + text.dropFirst()
    }
}
