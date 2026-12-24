import GameCore
import SwiftUI

/// Draws one piece in the current theme, scaled to fit.
struct PieceView: View {
    let piece: BoardPiece

    @Environment(\.theme) private var theme

    var body: some View {
        let style = theme.style(for: piece)
        let layers = theme.artwork(piece.shape)
        Canvas { context, size in
            let scale = min(size.width, size.height) / 100
            context.scaleBy(x: scale, y: scale)
            let body = layers.filter { $0.role == .body }
            // Outlining every part first leaves one clean edge around the whole piece.
            for layer in body {
                context.stroke(
                    layer.path, with: .color(style.outline),
                    style: StrokeStyle(lineWidth: 6, lineJoin: .round)
                )
            }
            for layer in body {
                context.fill(layer.path, with: .color(style.fill))
            }
            for layer in layers where layer.role == .line {
                context.stroke(
                    layer.path, with: .color(style.outline.opacity(0.7)),
                    style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round)
                )
            }
            for layer in layers where layer.role == .accent {
                context.fill(layer.path, with: .color(style.accent))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        ForEach(PieceShape.allCases, id: \.self) { shape in
            VStack {
                PieceView(piece: BoardPiece(shape: shape, side: .first))
                PieceView(piece: BoardPiece(shape: shape, side: .second))
            }
        }
    }
    .padding()
    .background(Theme.crownhead(board: .heather).board.darkSquare)
}
