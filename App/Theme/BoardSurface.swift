import SwiftUI

/// Draws the squares of a board, or a small part of one, in a skin's material.
/// Every texture is drawn by code from a fixed seed, so it never changes.
struct BoardSurface: View, Equatable {
    enum Pattern {
        /// Like the corner of a board, with a light square at the top left.
        case board
        case darkFirst, allDark
    }

    let skin: Skin
    var columns = 8
    var rows = 8
    var pattern = Pattern.board

    @Environment(\.displayScale) private var displayScale

    nonisolated static func == (one: BoardSurface, other: BoardSurface) -> Bool {
        one.skin == other.skin && one.columns == other.columns && one.rows == other.rows
            && one.pattern == other.pattern
    }

    var body: some View {
        GeometryReader { proxy in
            Image(uiImage: image(of: proxy.size)).resizable()
        }
        .accessibilityHidden(true)
    }

    private func image(of size: CGSize) -> UIImage {
        DrawingCache.shared.image("\(skin) \(columns)x\(rows) \(pattern)", size, displayScale) { context, size in
            let board = skin.look.board
            for row in 0..<rows {
                for column in 0..<columns {
                    // Whole pixels leave no seams between squares.
                    let left = (CGFloat(column) * size.width / CGFloat(columns)).rounded()
                    let right = (CGFloat(column + 1) * size.width / CGFloat(columns)).rounded()
                    let top = (CGFloat(row) * size.height / CGFloat(rows)).rounded()
                    let bottom = (CGFloat(row + 1) * size.height / CGFloat(rows)).rounded()
                    let frame = CGRect(x: left, y: top, width: right - left, height: bottom - top)
                    context.saveGState()
                    context.clip(to: frame)
                    // Draw on a 100 by 100 square that covers the cell.
                    let scale = max(frame.width, frame.height) / 100
                    context.translateBy(x: frame.midX - 50 * scale, y: frame.midY - 50 * scale)
                    context.scaleBy(x: scale, y: scale)
                    var painter = SquarePainter(
                        context: context, isDark: isDark(row + column),
                        random: SeededRandom(seed: UInt32(row * 8 + column + 7)))
                    painter.paint(skin, board)
                    context.restoreGState()
                }
            }
        }
    }

    private func isDark(_ index: Int) -> Bool {
        switch pattern {
        case .board: !index.isMultiple(of: 2)
        case .darkFirst: index.isMultiple(of: 2)
        case .allDark: true
        }
    }
}

/// A small repeatable random number generator.
private struct SeededRandom {
    private var state: UInt32

    init(seed: UInt32) { state = seed &* 2_654_435_761 &+ 1 }

    mutating func next(_ low: Double, _ high: Double) -> Double {
        state ^= state << 13
        state ^= state >> 17
        state ^= state << 5
        return low + (high - low) * Double(state) / 4_294_967_296
    }
}

private struct SquarePainter {
    let context: CGContext
    let isDark: Bool
    var random: SeededRandom

    mutating func paint(_ skin: Skin, _ board: Theme.Board) {
        switch skin {
        case .heather: fill(isDark ? board.darkSquare : board.lightSquare)
        case .retro: pixels()
        case .futuristic: panel()
        case .bricks: studs()
        case .walnut: wood()
        case .marble: stone()
        case .glacier: glass()
        case .atelier: geometry()
        case .ink: paper()
        case .neon: light()
        case .clockwork: metal()
        }
    }

    // MARK: Materials

    /// Three flat colors, mixed pixel by pixel to look like a gradient, as on
    /// computers that could show only a few colors at once.
    private func pixels() {
        fill(Color(hex: isDark ? 0x47825A : 0xF1E8BF))
        let thresholds: [[Double]] = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
        var bright = Path(), dim = Path()
        for row in 0..<25 {
            for column in 0..<25 {
                let depth = Double(row + column) / 24
                let threshold = (thresholds[row % 4][column % 4] + 0.5) / 16
                let pixel = CGRect(x: column * 4, y: row * 4, width: 4, height: 4)
                if depth < threshold { bright.addRect(pixel) }
                if depth - 1 > threshold { dim.addRect(pixel) }
            }
        }
        fill(bright, Color(hex: isDark ? 0x579364 : 0xFAF3D2))
        fill(dim, Color(hex: isDark ? 0x3A7249 : 0xE4D9A8))
        raise(4, light: Color(hex: isDark ? 0x86BC92 : 0xFFFFF0), dark: Color(hex: isDark ? 0x2F6640 : 0xC4B884))
    }

    /// A panel of faint hexagons with a bracket in each corner.
    private func panel() {
        isDark ? gradient(0x314253, 0x223040) : gradient(0xBCCBD8, 0xA2B4C3)
        let light = Color(hex: isDark ? 0x7FE3FF : 0x35576F)
        for column in -1..<6 {
            for row in -1..<5 {
                let center = CGPoint(
                    x: Double(column) * 21 + 8,
                    y: Double(row) * 24.25 + (column.isMultiple(of: 2) ? 4 : 16.12))
                var cell = Path()
                cell.addLines((0..<6).map { corner in
                    let angle = Double(corner) * .pi / 3
                    return CGPoint(x: center.x + 13 * cos(angle), y: center.y + 13 * sin(angle))
                })
                cell.closeSubpath()
                stroke(cell, light.opacity(isDark ? 0.13 : 0.16), 0.8)
            }
        }
        for (x, inward) in [(5.0, 13.0), (95, -13)] {
            for (y, down) in [(5.0, 13.0), (95, -13)] {
                let bracket = Path {
                    $0.addLines([CGPoint(x: x, y: y + down), CGPoint(x: x, y: y), CGPoint(x: x + inward, y: y)])
                }
                stroke(bracket, light.opacity(isDark ? 0.75 : 0.5), 1.6)
            }
        }
        let seam = Color(hex: 0x0A141C).opacity(0.55)
        stroke(segment(0, 0, 100, 0), seam, 2.4)
        stroke(segment(0, 0, 0, 100), seam, 2.4)
    }

    /// The top of a flat toy brick.
    private func studs() {
        let base = Color(hex: isDark ? 0x2A73B2 : 0xEADFC4)
        let light = Color(hex: isDark ? 0x5A9BD2 : 0xFFF8E6)
        let dark = Color(hex: isDark ? 0x1A5488 : 0xC2B48F)
        fill(base)
        for row in 0..<4 {
            for column in 0..<4 {
                let x = 12.5 + 25 * Double(column), y = 12.5 + 25 * Double(row)
                dot(x + 1.6, y + 2, 8, dark)
                dot(x, y, 7.6, light)
                dot(x + 0.5, y + 0.6, 7, base)
            }
        }
        raise(1.6, light: light, dark: dark)
    }

    private mutating func wood() {
        isDark ? gradient(0x82502F, 0x683C24) : gradient(0xE9CDA0, 0xDDBB86)
        let grain = Color(hex: isDark ? 0x45230F : 0xB98D55)
        for _ in 0..<9 {
            let y = random.next(0, 100), bend = random.next(-7, 7), sway = random.next(-7, 7)
            let opacity = random.next(0.12, 0.4), width = random.next(0.6, 2.2)
            var line = Path()
            line.move(to: CGPoint(x: 0, y: y))
            line.addCurve(
                to: CGPoint(x: 100, y: y + bend * 0.4),
                control1: CGPoint(x: 33, y: y + bend), control2: CGPoint(x: 66, y: y + sway))
            stroke(line, grain.opacity(opacity), width)
        }
    }

    private mutating func stone() {
        isDark ? gradient(0x3A3E44, 0x23262B) : gradient(0xFBFAF8, 0xECE9E5)
        let vein = Color(hex: isDark ? 0xA9AFB8 : 0xA39C94)
        for _ in 0..<3 {
            var point = CGPoint(x: random.next(-10, 60), y: random.next(-10, 30))
            var line = Path()
            line.move(to: point)
            for _ in 0..<4 {
                let end = CGPoint(x: point.x + random.next(8, 42), y: point.y + random.next(12, 40))
                line.addCurve(
                    to: end,
                    control1: CGPoint(x: point.x + random.next(0, 20), y: point.y + random.next(0, 16)),
                    control2: CGPoint(x: end.x - random.next(0, 16), y: end.y - random.next(0, 18)))
                point = end
            }
            let opacity = random.next(0.16, 0.42), width = random.next(0.6, 1.8)
            // A wide faint line under a thin one looks like depth in the stone.
            stroke(line, vein.opacity(opacity * 0.22), width * 5)
            stroke(line, vein.opacity(opacity), width)
        }
    }

    private mutating func glass() {
        isDark ? gradient(0x4F90AE, 0x2D6B8C) : gradient(0xF2FBFF, 0xCFE8F2)
        let reach = random.next(50, 80)
        fill(
            Path { $0.addLines([.zero, CGPoint(x: reach, y: 0), CGPoint(x: 0, y: reach)]) },
            .white.opacity(isDark ? 0.16 : 0.5))
        bevel(light: .white.opacity(isDark ? 0.5 : 0.95), dark: Color(hex: 0x1E5470).opacity(0.28))
    }

    private func geometry() {
        fill(Color(hex: isDark ? 0x4F7F7A : 0xF1E6D2))
        guard isDark else { return }
        var arc = Path()
        arc.move(to: CGPoint(x: 0, y: 100))
        arc.addCurve(
            to: CGPoint(x: 100, y: 0), control1: CGPoint(x: 0, y: 45), control2: CGPoint(x: 45, y: 0))
        arc.addLine(to: CGPoint(x: 100, y: 100))
        arc.closeSubpath()
        fill(arc, Color(hex: 0x457370))
    }

    private mutating func paper() {
        isDark ? gradient(0xC9BFA9, 0xBDB29A) : gradient(0xF6EFDF, 0xF1E8D4)
        if isDark {
            for index in 0..<13 {
                let x = Double(index * 16 - 92) + random.next(-2, 2)
                let lean = random.next(-3, 3), width = random.next(1, 2.4), opacity = random.next(0.25, 0.5)
                stroke(
                    segment(x, 100, x + 100 + lean, 0), Color(hex: 0x4A443B).opacity(opacity), width)
            }
        } else {
            for _ in 0..<5 {
                let x = random.next(5, 95), y = random.next(5, 95), radius = random.next(0.4, 1.2)
                dot(x, y, radius, Color(hex: 0x8C7F68).opacity(0.35))
            }
        }
    }

    private func light() {
        isDark ? gradient(0x140E33, 0x0D0824) : gradient(0x43379A, 0x352A80)
        let glow = Color(hex: 0x7B5CFF)
        stroke(Path(CGRect(x: 3.5, y: 3.5, width: 93, height: 93)), glow.opacity(0.18), 4)
        stroke(Path(CGRect(x: 1, y: 1, width: 98, height: 98)), glow.opacity(0.85), 1.6)
    }

    private mutating func metal() {
        isDark ? gradient(0x3B434C, 0x2A3037) : gradient(0xA9B2BB, 0x8D97A1)
        let bright: Color = isDark ? .black : .white
        let dull = Color(hex: isDark ? 0x6B7680 : 0x5C6670)
        for index in 0..<26 {
            let y = Double(index * 4) + random.next(-1, 1)
            let color = index.isMultiple(of: 2) ? dull : bright
            stroke(segment(0, y, 100, y), color.opacity(random.next(0.05, 0.24)), 1)
        }
        bevel(light: .white.opacity(0.3), dark: .black.opacity(0.4))
        guard isDark else { return }
        for x in [9.0, 91.0] {
            for y in [9.0, 91.0] {
                dot(x, y, 3.4, Color(hex: 0xC98F3A))
                dot(x - 0.8, y - 0.8, 1.5, Color(hex: 0xFBE7A8))
            }
        }
    }

    // MARK: Strokes

    private func fill(_ color: Color) {
        fill(Path(CGRect(x: 0, y: 0, width: 100, height: 100)), color)
    }

    private func fill(_ path: Path, _ color: Color) {
        context.fill(path, [color], from: .zero, to: .zero)
    }

    private func gradient(_ from: UInt32, _ to: UInt32) {
        context.fill(
            Path(CGRect(x: 0, y: 0, width: 100, height: 100)), [Color(hex: from), Color(hex: to)],
            from: .zero, to: CGPoint(x: 100, y: 100))
    }

    private func stroke(_ path: Path, _ color: Color, _ width: Double) {
        context.stroke(path, color, StrokeStyle(lineWidth: width))
    }

    private func segment(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) -> Path {
        Path { $0.addLines([CGPoint(x: x1, y: y1), CGPoint(x: x2, y: y2)]) }
    }

    private func dot(_ x: Double, _ y: Double, _ radius: Double, _ color: Color) {
        fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)), color)
    }

    /// Makes the square look raised, with solid edges that meet at the corners.
    private func raise(_ width: Double, light: Color, dark: Color) {
        let inner = 100 - width
        func edge(_ corner: CGPoint, _ inside: CGPoint) -> Path {
            Path {
                $0.addLines([
                    CGPoint(x: 100, y: 0), corner, CGPoint(x: 0, y: 100),
                    CGPoint(x: width, y: inner), inside, CGPoint(x: inner, y: width),
                ])
                $0.closeSubpath()
            }
        }
        fill(edge(.zero, CGPoint(x: width, y: width)), light)
        fill(edge(CGPoint(x: 100, y: 100), CGPoint(x: inner, y: inner)), dark)
    }

    /// Light on the top and left edges, and shade on the others.
    private func bevel(light: Color, dark: Color) {
        stroke(
            Path { $0.addLines([CGPoint(x: 1, y: 99), CGPoint(x: 1, y: 1), CGPoint(x: 99, y: 1)]) }, light, 1.8)
        stroke(
            Path { $0.addLines([CGPoint(x: 1, y: 99), CGPoint(x: 99, y: 99), CGPoint(x: 99, y: 1)]) }, dark, 2)
    }
}

/// The rim around a full board.
private struct BoardFrame: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .clipShape(.rect(cornerRadius: 3))
            .overlay { RoundedRectangle(cornerRadius: 3).stroke(theme.board.frameTrim, lineWidth: 1).allowsHitTesting(false) }
            .padding(5)
            .background(
                LinearGradient(colors: theme.board.frame, startPoint: .topLeading, endPoint: .bottomTrailing),
                in: .rect(cornerRadius: 8))
    }
}

extension View {
    func boardFrame() -> some View { modifier(BoardFrame()) }
}
