import GameCore
import SwiftUI

/// Every color and piece drawing in the app. A new look is a new `Theme` value;
/// no screen needs to change.
struct Theme: Sendable {
    struct Board: Sendable {
        /// The material the squares are drawn in.
        var skin: Skin
        /// The main color of each kind of square.
        var lightSquare: Color
        var darkSquare: Color
        /// The numbers and letters on each kind of square.
        var lightSquareLabel: Color
        var darkSquareLabel: Color
        /// Marks the selected piece, its moves, hints, and the last move.
        var highlight: Color
        /// Outlines marks so they stand out without relying on color.
        var highlightEdge: Color
        var check: Color
        var frame: [Color]
        var frameTrim: Color
        /// Symbols and rank emblems, and the shape behind them.
        var badge: Color
        var badgeFill: Color
    }

    struct PieceStyle: Sendable {
        /// The direction in which the fill gets darker.
        enum Shading: Sendable {
            case across, down, diagonal
        }

        var fill: [Color]
        var outline: Color
        var line: Color
        var accent: [Color]
        var outlineWidth: Double
        var lineWidth: Double
        var shading: Shading
        var shine: Color
        var shade: Color
        var glow: Color?
        /// How dark the shadow under the piece is, from 0 to 1.
        var shadow: Double
        /// Keeps the outline as sharp as the drawing's own corners.
        var hasSquareCorners: Bool

        init(
            fill: [UInt32], outline: UInt32, line: UInt32, accent: [UInt32],
            outlineWidth: Double, lineWidth: Double, shading: Shading,
            shine: Color = .clear, shade: Color = .clear, glow: Color? = nil, shadow: Double = 0,
            hasSquareCorners: Bool = false
        ) {
            self.fill = fill.map { Color(hex: $0) }
            self.outline = Color(hex: outline)
            self.line = Color(hex: line)
            self.accent = accent.map { Color(hex: $0) }
            self.outlineWidth = outlineWidth
            self.lineWidth = lineWidth
            self.shading = shading
            self.shine = shine
            self.shade = shade
            self.glow = glow
            self.shadow = shadow
            self.hasSquareCorners = hasSquareCorners
        }
    }

    var background: Color
    var panel: Color
    var tint: Color
    var accent: Color
    /// Fills the main button on each screen, behind white text.
    var button: Color
    /// Marks mistakes and problems in text and symbols.
    var warning: Color
    var titleDesign: Font.Design
    var board: Board
    /// The style of the pieces, which can differ from the board's.
    var pieces: Skin
    /// White in chess and Light in checkers.
    var palePieces: PieceStyle
    /// Black in chess and Dark in checkers.
    var deepPieces: PieceStyle

    init(board: Skin, pieces: Skin) {
        let look = board.look
        background = look.background
        panel = look.panel
        tint = look.tint
        accent = look.accent
        button = look.button
        warning = Color(light: 0xB01E42, dark: 0xFF8FA3)
        titleDesign = look.titleDesign
        self.board = look.board
        self.pieces = pieces
        (palePieces, deepPieces) = pieces.pieceStyles
    }

    func artwork(_ shape: PieceShape) -> [ArtworkLayer] { pieces.pieceSet[shape] }

    func style(for piece: BoardPiece) -> PieceStyle {
        let isPale: Bool = switch piece.shape {
        case .checker, .crownedChecker: piece.side == .light
        default: piece.side == .white
        }
        return isPale ? palePieces : deepPieces
    }
}

extension EnvironmentValues {
    @Entry var theme = Theme(board: .heather, pieces: .heather)
}

/// The main action on a screen.
private struct ProminentButton: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .buttonStyle(.borderedProminent)
            .tint(theme.button)
            .foregroundStyle(.white)
    }
}

extension View {
    func prominentButton() -> some View { modifier(ProminentButton()) }
}

extension Color {
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }

    /// A color that follows light and dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat(hex >> 16 & 0xFF) / 255,
            green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
