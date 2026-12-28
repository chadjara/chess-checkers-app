import GameCore
import SwiftUI

/// Draws one piece in the current theme, scaled to fit.
struct PieceView: View {
    let piece: BoardPiece

    @Environment(\.theme) private var theme

    var body: some View {
        let style = theme.style(for: piece)
        let layers = theme.artwork(piece.shape)
        let isDisc = piece.shape == .checker || piece.shape == .crownedChecker
        Canvas { context, size in
            let side = min(size.width, size.height)
            context.scaleBy(x: side / 100, y: side / 100)
            if let glow = style.glow {
                context.addFilter(.shadow(color: glow, radius: 4))
            } else if style.shadow > 0 {
                context.addFilter(.shadow(color: .black.opacity(style.shadow), radius: 2.5, y: 2.5))
            }
            // Drawing into one layer gives the whole piece a single shadow.
            context.drawLayer { draw(layers, style, isDisc: isDisc, in: &$0) }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func draw(
        _ layers: [ArtworkLayer], _ style: Theme.PieceStyle, isDisc: Bool, in context: inout GraphicsContext
    ) {
        let fill = shading(style.fill, style, isDisc)
        let accent = shading(style.accent, style, isDisc)
        // Outlining every part first leaves one clean edge around the whole piece.
        for layer in layers where layer.role == .body {
            context.stroke(
                layer.path, with: .color(style.outline),
                style: StrokeStyle(lineWidth: style.outlineWidth, lineJoin: .round))
        }
        for layer in layers {
            switch layer.role {
            case .body: context.fill(layer.path, with: fill)
            case .accent: context.fill(layer.path, with: accent)
            case .shine: context.fill(layer.path, with: .color(style.shine))
            case .line:
                context.stroke(
                    layer.path, with: .color(style.line),
                    style: StrokeStyle(lineWidth: style.lineWidth, lineCap: .round, lineJoin: .round))
            }
        }
    }

    /// Light falls across a standing piece, and diagonally over a flat one.
    private func shading(
        _ colors: [Color], _ style: Theme.PieceStyle, _ isDisc: Bool
    ) -> GraphicsContext.Shading {
        guard colors.count > 1 else { return .color(colors[0]) }
        let (start, end) = switch style.shading {
        case .across where !isDisc: (CGPoint(x: 24, y: 0), CGPoint(x: 76, y: 0))
        case .down: (CGPoint(x: 0, y: 10), CGPoint(x: 0, y: 92))
        default: (CGPoint(x: 18, y: 10), CGPoint(x: 82, y: 92))
        }
        return .linearGradient(Gradient(colors: colors), startPoint: start, endPoint: end)
    }
}
