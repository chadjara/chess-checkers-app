import GameCore
import SwiftUI

/// Every color and piece drawing in the app. A new look is a new `Theme` value;
/// no screen needs to change.
struct Theme: Sendable {
    struct Board: Sendable {
        var lightSquare: Color
        var darkSquare: Color
        /// Marks the selected piece, its moves, hints, and the last move.
        var highlight: Color
        /// Outlines marks so they stand out without relying on color.
        var highlightEdge: Color
        var check: Color
    }

    struct PieceStyle: Sendable {
        var fill: Color
        var outline: Color
        var accent: Color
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
    /// White in chess and Light in checkers.
    var palePieces: PieceStyle
    /// Black in chess and Dark in checkers.
    var deepPieces: PieceStyle
    var artwork: @Sendable (PieceShape) -> [ArtworkLayer]

    func style(for piece: BoardPiece) -> PieceStyle {
        let isPale: Bool = switch piece.shape {
        case .checker, .crownedChecker: piece.side == .light
        default: piece.side == .white
        }
        return isPale ? palePieces : deepPieces
    }
}

extension Theme {
    static func crownhead(board: BoardStyle) -> Theme {
        Theme(
            background: Color(light: 0xF6F3F8, dark: 0x17121F),
            panel: Color(light: 0xFFFFFF, dark: 0x251D32),
            tint: Color(light: 0x5A467F, dark: 0xCDBDEB),
            accent: Color(light: 0x8A5D0F, dark: 0xE3B04B),
            button: Color(light: 0x5A467F, dark: 0x7B62AB),
            warning: Color(light: 0xB01E42, dark: 0xFF8FA3),
            titleDesign: .serif,
            board: Board(
                lightSquare: board.lightSquare,
                darkSquare: board.darkSquare,
                highlight: Color(hex: 0xF0BC4E),
                highlightEdge: Color(hex: 0x33264A),
                check: Color(hex: 0xC2264B)
            ),
            palePieces: PieceStyle(
                fill: Color(hex: 0xFBF7EE), outline: Color(hex: 0x33264A), accent: Color(hex: 0xC08A2B)
            ),
            deepPieces: PieceStyle(
                fill: Color(hex: 0x33264A), outline: Color(hex: 0xEDE6F5), accent: Color(hex: 0xE3B04B)
            ),
            artwork: { PieceArtwork.layers(for: $0) }
        )
    }
}

extension EnvironmentValues {
    @Entry var theme = Theme.crownhead(board: .heather)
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
    fileprivate convenience init(hex: UInt32) {
        self.init(
            red: CGFloat(hex >> 16 & 0xFF) / 255,
            green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
