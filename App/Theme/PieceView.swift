import GameCore
import SwiftUI

/// Shows one piece in the current theme, scaled to fit.
struct PieceView: View {
    let piece: BoardPiece

    @Environment(\.theme) private var theme
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { proxy in
            Image(uiImage: image(of: proxy.size)).resizable()
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func image(of size: CGSize) -> UIImage {
        DrawingCache.shared.image(
            "\(theme.pieces) \(piece.shape) \(piece.side)", size, displayScale
        ) { context, size in
            let scale = min(size.width, size.height) / 100
            let style = theme.style(for: piece)
            if let glow = style.glow {
                context.setShadow(offset: .zero, blur: 9 * scale, color: UIColor(glow).cgColor)
            } else if style.shadow > 0 {
                // Shadows ignore the flipped drawing, so down is negative.
                context.setShadow(
                    offset: CGSize(width: 0, height: -2.5 * scale), blur: 5 * scale,
                    color: UIColor.black.withAlphaComponent(style.shadow).cgColor)
            }
            context.scaleBy(x: scale, y: scale)
            // Drawing into one layer gives the whole piece a single shadow.
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            draw(style, in: context)
            context.endTransparencyLayer()
        }
    }

    private func draw(_ style: Theme.PieceStyle, in context: CGContext) {
        let layers = theme.artwork(piece.shape)
        let (start, end) = light(style.shading)
        // Outlining every part first leaves one clean edge around the whole piece.
        for layer in layers where layer.role == .body {
            context.stroke(
                layer.path, style.outline,
                StrokeStyle(lineWidth: style.outlineWidth, lineJoin: style.hasSquareCorners ? .miter : .round))
        }
        for layer in layers {
            switch layer.role {
            case .body: context.fill(layer.path, style.fill, from: start, to: end)
            case .accent: context.fill(layer.path, style.accent, from: start, to: end)
            case .shine: context.fill(layer.path, [style.shine], from: start, to: end)
            case .shade: context.fill(layer.path, [style.shade], from: start, to: end)
            case .ink: context.fill(layer.path, [style.line], from: start, to: end)
            case .line:
                context.stroke(
                    layer.path, style.line,
                    StrokeStyle(lineWidth: style.lineWidth, lineCap: .round, lineJoin: .round))
            }
        }
    }

    /// Light falls across a standing piece, and diagonally over a flat one.
    private func light(_ shading: Theme.PieceStyle.Shading) -> (CGPoint, CGPoint) {
        let isFlat = piece.shape == .checker || piece.shape == .crownedChecker
        return switch shading {
        case .across where !isFlat: (CGPoint(x: 24, y: 0), CGPoint(x: 76, y: 0))
        case .down: (CGPoint(x: 0, y: 10), CGPoint(x: 0, y: 92))
        default: (CGPoint(x: 18, y: 10), CGPoint(x: 82, y: 92))
        }
    }
}
