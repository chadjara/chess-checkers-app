/// Reading and writing positions in the style of PDN, the usual text format for
/// checkers: "B:W21,22,K30:B1,2" is Dark ("B") to move, with a Light king on 30.
/// A final ":H12" records quiet moves when there are any.
extension CheckersPosition {
    public var notation: String {
        func list(_ side: Side) -> String {
            var items: [String] = []
            forEachBit(in: pieces(of: side)) { index in
                items.append((kings & (1 << UInt32(index)) != 0 ? "K" : "") + String(index + 1))
            }
            return items.joined(separator: ",")
        }
        let base = "\(sideToMove == .dark ? "B" : "W"):W\(list(.light)):B\(list(.dark))"
        return quietMoves > 0 ? base + ":H\(quietMoves)" : base
    }

    public init(notation: String) throws {
        let fields = notation.split(separator: ":", omittingEmptySubsequences: false)
        guard fields.count == 3 || fields.count == 4 else {
            throw PositionError("A checkers position needs three or four fields")
        }
        guard fields[1].hasPrefix("W"), fields[2].hasPrefix("B") else {
            throw PositionError("Expected Light's pieces, then Dark's")
        }

        let side: Side
        switch fields[0] {
        case "B": side = .dark
        case "W": side = .light
        default: throw PositionError("Unknown side to move")
        }
        self.init(dark: 0, light: 0, sideToMove: side)

        light = try readPieces(fields[1].dropFirst())
        dark = try readPieces(fields[2].dropFirst())
        guard dark & light == 0 else { throw PositionError("Two pieces share a square") }
        guard dark & ~kings & Self.kingRow(for: .dark) == 0,
              light & ~kings & Self.kingRow(for: .light) == 0
        else { throw PositionError("A regular piece cannot stand on its king row") }

        if fields.count == 4 {
            guard fields[3].hasPrefix("H"), let count = Int(fields[3].dropFirst()), count >= 0 else {
                throw PositionError("Bad quiet move count")
            }
            quietMoves = count
        }
    }

    private mutating func readPieces(_ list: Substring) throws -> UInt32 {
        guard !list.isEmpty else { return 0 }
        var mask: UInt32 = 0
        for item in list.split(separator: ",", omittingEmptySubsequences: false) {
            let isKing = item.hasPrefix("K")
            guard let number = Int(isKing ? item.dropFirst() : item),
                  let square = CheckersSquare(number),
                  mask & square.bit == 0
            else { throw PositionError("Bad piece \"\(item)\"") }
            mask |= square.bit
            if isKing { kings |= square.bit }
        }
        return mask
    }
}
