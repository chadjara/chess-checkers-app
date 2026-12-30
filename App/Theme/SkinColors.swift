import SwiftUI

/// The colors of every skin. Tests of contrast between pieces, squares, text, and
/// marks were made with these values, so change them with care.
extension Skin {
    /// The app's colors and the board while this skin's board is in use.
    var look: Look {
        switch self {
        case .heather:
            Look(
                background: Color(light: 0xF6F3F8, dark: 0x17121F),
                panel: Color(light: 0xFFFFFF, dark: 0x251D32),
                tint: Color(light: 0x5A467F, dark: 0xCDBDEB),
                accent: Color(light: 0x8A5D0F, dark: 0xE3B04B),
                button: Color(light: 0x5A467F, dark: 0x7B62AB),
                titleDesign: .serif,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0xE8E2EC), darkSquare: Color(hex: 0x7C6E94),
                    lightSquareLabel: Color(hex: 0x5A467F), darkSquareLabel: Color(hex: 0xFFFFFF),
                    highlight: Color(hex: 0xF0BC4E), highlightEdge: Color(hex: 0x33264A), check: Color(hex: 0xC2264B),
                    frame: [Color(hex: 0x5A467F), Color(hex: 0x33264A)], frameTrim: Color(hex: 0xC08A2B),
                    badge: Color(hex: 0xF0BC4E), badgeFill: Color(hex: 0x33264A)))
        case .retro:
            Look(
                background: Color(light: 0xE3E0D9, dark: 0x17191F),
                panel: Color(light: 0xFFFFFF, dark: 0x262A34),
                tint: Color(light: 0x0A246A, dark: 0xA6CAF0),
                accent: Color(light: 0x8A4B00, dark: 0xF0C040),
                button: Color(light: 0x0A246A, dark: 0x2F5FB0),
                titleDesign: .monospaced,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0xF1E8BF), darkSquare: Color(hex: 0x47825A),
                    lightSquareLabel: Color(hex: 0x4A4326), darkSquareLabel: Color(hex: 0xFFFFFF),
                    highlight: Color(hex: 0xFFD83D), highlightEdge: Color(hex: 0x101014), check: Color(hex: 0xC81E1E),
                    frame: [Color(hex: 0xFFFFFF), Color(hex: 0x6E6E72)], frameTrim: Color(hex: 0x3A3A40),
                    badge: Color(hex: 0xFFD83D), badgeFill: Color(hex: 0x0A246A)))
        case .futuristic:
            Look(
                background: Color(light: 0xEDF2F6, dark: 0x0B1118),
                panel: Color(light: 0xFFFFFF, dark: 0x17212C),
                tint: Color(light: 0x0B5A78, dark: 0x7FE3FF),
                accent: Color(light: 0xA84300, dark: 0xFFA05C),
                button: Color(light: 0x0B5A78, dark: 0x126C8F),
                titleDesign: .rounded,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0xAFC0CE), darkSquare: Color(hex: 0x2A3948),
                    lightSquareLabel: Color(hex: 0x14212E), darkSquareLabel: Color(hex: 0x9FEBFF),
                    highlight: Color(hex: 0x5CF0C0), highlightEdge: Color(hex: 0x0A1A20), check: Color(hex: 0xE0304A),
                    frame: [Color(hex: 0xDCE5EC), Color(hex: 0x7F93A5)], frameTrim: Color(hex: 0x00B8E6),
                    badge: Color(hex: 0x7FE3FF), badgeFill: Color(hex: 0x14212E)))
        case .bricks:
            Look(
                background: Color(light: 0xFFF8E8, dark: 0x1A1A1F),
                panel: Color(light: 0xFFFFFF, dark: 0x2A2A31),
                tint: Color(light: 0xB3211A, dark: 0xFFC93D),
                accent: Color(light: 0x1B62A5, dark: 0x6FB8F5),
                button: Color(light: 0xB3211A, dark: 0xB3211A),
                titleDesign: .rounded,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0xEADFC4), darkSquare: Color(hex: 0x2A73B2),
                    lightSquareLabel: Color(hex: 0x4A3F22), darkSquareLabel: Color(hex: 0xFFFFFF),
                    highlight: Color(hex: 0xFFD02E), highlightEdge: Color(hex: 0x2A2A2E), check: Color(hex: 0xE5352B),
                    frame: [Color(hex: 0xD92C22), Color(hex: 0xA81A12)], frameTrim: Color(hex: 0xFFCF1F),
                    badge: Color(hex: 0xFFCF1F), badgeFill: Color(hex: 0xB3211A)))
        case .walnut:
            Look(
                background: Color(light: 0xF7F1E8, dark: 0x1B130D),
                panel: Color(light: 0xFFFDF9, dark: 0x2A1F16),
                tint: Color(light: 0x6E4223, dark: 0xE8C08F),
                accent: Color(light: 0x8A5A12, dark: 0xE6B35A),
                button: Color(light: 0x6E4223, dark: 0x8F5D36),
                titleDesign: .serif,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0xE3C495), darkSquare: Color(hex: 0x75452B),
                    lightSquareLabel: Color(hex: 0x6E4223), darkSquareLabel: Color(hex: 0xF7DFB0),
                    highlight: Color(hex: 0xA9DB72), highlightEdge: Color(hex: 0x1F2A10), check: Color(hex: 0xD81E3F),
                    frame: [Color(hex: 0x5E3620), Color(hex: 0x2F180C)], frameTrim: Color(hex: 0xC98F3A),
                    badge: Color(hex: 0xE6B35A), badgeFill: Color(hex: 0x2F180C)))
        case .marble:
            Look(
                background: Color(light: 0xF4F3F1, dark: 0x121315),
                panel: Color(light: 0xFFFFFF, dark: 0x1F2124),
                tint: Color(light: 0x2F3338, dark: 0xE6E2DA),
                accent: Color(light: 0x86611A, dark: 0xDDB45F),
                button: Color(light: 0x2F3338, dark: 0x75591F),
                titleDesign: .serif,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0xF4F2EF), darkSquare: Color(hex: 0x2F3338),
                    lightSquareLabel: Color(hex: 0x5C5751), darkSquareLabel: Color(hex: 0xE9E4DA),
                    highlight: Color(hex: 0xEDBE55), highlightEdge: Color(hex: 0x1A1C1F), check: Color(hex: 0xD3264A),
                    frame: [Color(hex: 0x2B2E33), Color(hex: 0x0F1012)], frameTrim: Color(hex: 0xCFA045),
                    badge: Color(hex: 0xEDBE55), badgeFill: Color(hex: 0x1A1C1F)))
        case .glacier:
            Look(
                background: Color(light: 0xEEF7FB, dark: 0x0A1922),
                panel: Color(light: 0xFFFFFF, dark: 0x142A37),
                tint: Color(light: 0x17608A, dark: 0xA9DFF5),
                accent: Color(light: 0x1F6A90, dark: 0x7FD0EE),
                button: Color(light: 0x17608A, dark: 0x22709A),
                titleDesign: .rounded,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0xE3F3F9), darkSquare: Color(hex: 0x3E7C9B),
                    lightSquareLabel: Color(hex: 0x1E5470), darkSquareLabel: Color(hex: 0xFFFFFF),
                    highlight: Color(hex: 0xFFC94D), highlightEdge: Color(hex: 0x0B2F44), check: Color(hex: 0xC2264B),
                    frame: [Color(hex: 0x3E86B5), Color(hex: 0x145078)], frameTrim: Color(hex: 0xD8F4FF),
                    badge: Color(hex: 0xFFC94D), badgeFill: Color(hex: 0x0B2F44)))
        case .atelier:
            Look(
                background: Color(light: 0xF6F0E4, dark: 0x161616),
                panel: Color(light: 0xFFFFFF, dark: 0x242424),
                tint: Color(light: 0x2F5F5B, dark: 0x9CCFC8),
                accent: Color(light: 0xB9321F, dark: 0xF5B921),
                button: Color(light: 0x2F5F5B, dark: 0x3A736D),
                titleDesign: .default,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0xF1E6D2), darkSquare: Color(hex: 0x4A7975),
                    lightSquareLabel: Color(hex: 0x2F5F5B), darkSquareLabel: Color(hex: 0xFFFDF7),
                    highlight: Color(hex: 0xF5B921), highlightEdge: Color(hex: 0x1D1D1F), check: Color(hex: 0xD4351F),
                    frame: [Color(hex: 0x1D1D1F), Color(hex: 0x1D1D1F)], frameTrim: Color(hex: 0xF1E6D2),
                    badge: Color(hex: 0xF5B921), badgeFill: Color(hex: 0x1D1D1F)))
        case .ink:
            Look(
                background: Color(light: 0xF7F1E3, dark: 0x171512),
                panel: Color(light: 0xFFFCF4, dark: 0x25221D),
                tint: Color(light: 0x1F1D1A, dark: 0xEFE6D3),
                accent: Color(light: 0xB02A18, dark: 0xF0806A),
                button: Color(light: 0x1F1D1A, dark: 0x9E2A1A),
                titleDesign: .serif,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0xF3ECDB), darkSquare: Color(hex: 0xB5AA92),
                    lightSquareLabel: Color(hex: 0x5F5747), darkSquareLabel: Color(hex: 0x1B1A18),
                    highlight: Color(hex: 0xF2A33A), highlightEdge: Color(hex: 0x1B1A18), check: Color(hex: 0xC8321F),
                    frame: [Color(hex: 0x2A2826), Color(hex: 0x141311)], frameTrim: Color(hex: 0xC8321F),
                    badge: Color(hex: 0xF2A33A), badgeFill: Color(hex: 0x1B1A18)))
        case .neon:
            Look(
                background: Color(light: 0xF3F1FC, dark: 0x0B0818),
                panel: Color(light: 0xFFFFFF, dark: 0x18122E),
                tint: Color(light: 0x5A35D6, dark: 0x9FEFFF),
                accent: Color(light: 0xB0187E, dark: 0xFF7BD2),
                button: Color(light: 0x5A35D6, dark: 0x6D45EE),
                titleDesign: .monospaced,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0x3C318D), darkSquare: Color(hex: 0x110B2C),
                    lightSquareLabel: Color(hex: 0xD5CCFF), darkSquareLabel: Color(hex: 0xA996FF),
                    highlight: Color(hex: 0xFFE45C), highlightEdge: Color(hex: 0x120B2C), check: Color(hex: 0xFF4D6D),
                    frame: [Color(hex: 0x1A1140), Color(hex: 0x0B0818)], frameTrim: Color(hex: 0x7B5CFF),
                    badge: Color(hex: 0x5CF2FF), badgeFill: Color(hex: 0x120B2C)))
        case .clockwork:
            Look(
                background: Color(light: 0xEFF1F3, dark: 0x14181C),
                panel: Color(light: 0xFFFFFF, dark: 0x21272D),
                tint: Color(light: 0x3B4650, dark: 0xD3DCE4),
                accent: Color(light: 0x8A5413, dark: 0xE9A85F),
                button: Color(light: 0x3B4650, dark: 0x8F5720),
                titleDesign: .serif,
                board: Theme.Board(
                    skin: self,
                    lightSquare: Color(hex: 0x9BA5AE), darkSquare: Color(hex: 0x333A42),
                    lightSquareLabel: Color(hex: 0x14181C), darkSquareLabel: Color(hex: 0xDCE3E9),
                    highlight: Color(hex: 0x7FE0F0), highlightEdge: Color(hex: 0x10181D), check: Color(hex: 0xD81E3F),
                    frame: [Color(hex: 0xC9963A), Color(hex: 0x7A5010)], frameTrim: Color(hex: 0xFBE7A8),
                    badge: Color(hex: 0xFBE7A8), badgeFill: Color(hex: 0x3A2808)))
        }
    }

    /// White in chess and Light in checkers, then Black and Dark.
    var pieceStyles: (pale: Theme.PieceStyle, deep: Theme.PieceStyle) {
        typealias PieceStyle = Theme.PieceStyle
        return switch self {
        case .heather:
            (
                pale: PieceStyle(
                    fill: [0xFBF7EE, 0xFBF7EE], outline: 0x33264A, line: 0x6F657B,
                    accent: [0xC08A2B], outlineWidth: 6, lineWidth: 2.6,
                    shading: .down),
                deep: PieceStyle(
                    fill: [0x33264A, 0x33264A], outline: 0xEDE6F5, line: 0xB5ACC2,
                    accent: [0xE3B04B], outlineWidth: 6, lineWidth: 2.6,
                    shading: .down))
        case .retro:
            (
                pale: PieceStyle(
                    fill: [0xF3EBCB, 0xF3EBCB], outline: 0x101014, line: 0x6B6040,
                    accent: [0xC03028], outlineWidth: 8, lineWidth: 2,
                    shading: .down, shine: Color(hex: 0xFFFFFF),
                    shade: Color(hex: 0xBDAF7E), hasSquareCorners: true),
                deep: PieceStyle(
                    fill: [0x4B5268, 0x4B5268], outline: 0xD9DEEA, line: 0x14161F,
                    accent: [0xF0B030], outlineWidth: 8, lineWidth: 2,
                    shading: .down, shine: Color(hex: 0x8D97B5),
                    shade: Color(hex: 0x2A2E3D), hasSquareCorners: true))
        case .futuristic:
            (
                pale: PieceStyle(
                    fill: [0xFFFFFF, 0xEEF3F7, 0xB4C3D0], outline: 0x14212E, line: 0x8FA3B4,
                    accent: [0x00B8E6, 0x0090C8], outlineWidth: 4.4, lineWidth: 1.4,
                    shading: .across, shadow: 0.4),
                deep: PieceStyle(
                    fill: [0x4A5663, 0x232C36, 0x0E141A], outline: 0xFFC49A, line: 0x6B7B8B,
                    accent: [0xFFC08A, 0xFF7A1F], outlineWidth: 3, lineWidth: 1.4,
                    shading: .across, shadow: 0.4))
        case .bricks:
            (
                pale: PieceStyle(
                    fill: [0xFBFAF5, 0xECEAE1], outline: 0x2A2A2E, line: 0x8F8D84,
                    accent: [0xFFCF1F, 0xF5B800], outlineWidth: 4.8, lineWidth: 1.3,
                    shading: .down, shine: Color(hex: 0xFFFFFF).opacity(0.8),
                    shade: Color(hex: 0x000000).opacity(0.16), shadow: 0.35, hasSquareCorners: true),
                deep: PieceStyle(
                    fill: [0x3A3B42, 0x2A2B31], outline: 0xF2F0E8, line: 0x0E0E11,
                    accent: [0xE5352B, 0xC9241B], outlineWidth: 4.8, lineWidth: 1.3,
                    shading: .down, shine: Color(hex: 0xFFFFFF).opacity(0.25),
                    shade: Color(hex: 0x000000).opacity(0.35), shadow: 0.35, hasSquareCorners: true))
        case .walnut:
            (
                pale: PieceStyle(
                    fill: [0xF7DFB0, 0xE9C68A, 0xB98A4E], outline: 0x3A2010, line: 0x8A5E2E,
                    accent: [0x8A2F1B, 0x6B2013], outlineWidth: 5.2, lineWidth: 1.8,
                    shading: .across, shadow: 0.35),
                deep: PieceStyle(
                    fill: [0x7A4A30, 0x4A2818, 0x22110A], outline: 0xF0D9B0, line: 0xB07C4F,
                    accent: [0xF2C879, 0xC98F3A], outlineWidth: 3.2, lineWidth: 1.8,
                    shading: .across, shadow: 0.35))
        case .marble:
            (
                pale: PieceStyle(
                    fill: [0xFFFFFF, 0xF1EFEC, 0xBDB8B2], outline: 0x4B4640, line: 0xB0A9A1,
                    accent: [0xF3D98B, 0xB8862D, 0x8A5F17], outlineWidth: 4.8, lineWidth: 1.5,
                    shading: .across, shadow: 0.35),
                deep: PieceStyle(
                    fill: [0x5B5F66, 0x2B2E33, 0x121417], outline: 0xE9E4DA, line: 0x7D828A,
                    accent: [0xF8E3A0, 0xCFA045, 0x95691F], outlineWidth: 3.2, lineWidth: 1.5,
                    shading: .across, shadow: 0.35))
        case .glacier:
            (
                pale: PieceStyle(
                    fill: [0xFFFFFF, 0xDDF3FB, 0x9FD3E8], outline: 0x1E5470, line: 0x5FA3C0,
                    accent: [0x2E7FA6, 0x1E5470], outlineWidth: 5.2, lineWidth: 2,
                    shading: .diagonal, shine: Color(hex: 0xFFFFFF).opacity(0.95), shadow: 0.3),
                deep: PieceStyle(
                    fill: [0x3E86B5, 0x145078, 0x062A47], outline: 0xD8F4FF, line: 0x8CCBE8,
                    accent: [0xEAFBFF, 0xA8E1F5], outlineWidth: 4, lineWidth: 2,
                    shading: .diagonal, shine: Color(hex: 0xD8F4FF).opacity(0.6), shadow: 0.3))
        case .atelier:
            (
                pale: PieceStyle(
                    fill: [0xFFFDF7, 0xFFFDF7], outline: 0x1D1D1F, line: 0x1D1D1F,
                    accent: [0xE0452F], outlineWidth: 4.8, lineWidth: 2.4,
                    shading: .down),
                deep: PieceStyle(
                    fill: [0x1D1D1F, 0x1D1D1F], outline: 0xFFFDF7, line: 0xFFFDF7,
                    accent: [0xF5B921], outlineWidth: 4.8, lineWidth: 2.4,
                    shading: .down))
        case .ink:
            (
                pale: PieceStyle(
                    fill: [0xFFFDF6, 0xFAF3E3], outline: 0x1B1A18, line: 0x1B1A18,
                    accent: [0xC8321F], outlineWidth: 6.8, lineWidth: 2.6,
                    shading: .down),
                deep: PieceStyle(
                    fill: [0x2A2826, 0x141311], outline: 0xFAF3E3, line: 0xFAF3E3,
                    accent: [0xE5533C], outlineWidth: 4.8, lineWidth: 2.6,
                    shading: .down))
        case .neon:
            (
                pale: PieceStyle(
                    fill: [0xD6FCFF, 0x4FDDF0], outline: 0x052029, line: 0x0B5F73,
                    accent: [0x0B4A5C, 0x062C3A], outlineWidth: 5, lineWidth: 1.8,
                    shading: .down, glow: Color(hex: 0x5CF2FF)),
                deep: PieceStyle(
                    fill: [0x4A0F3D, 0x270820], outline: 0xFF7AD2, line: 0xFF7AD2,
                    accent: [0xFFE1F5, 0xFFB3E3], outlineWidth: 5, lineWidth: 1.8,
                    shading: .down, glow: Color(hex: 0xFF5FC8)))
        case .clockwork:
            (
                pale: PieceStyle(
                    fill: [0xFBE7A8, 0xD9A441, 0x8F6118], outline: 0x2A1A06, line: 0x7A5010,
                    accent: [0x7A4A12, 0x4A2A06], outlineWidth: 5.2, lineWidth: 1.6,
                    shading: .across, shadow: 0.45),
                deep: PieceStyle(
                    fill: [0x8C97A3, 0x46505B, 0x1D242B], outline: 0xF0F3F6, line: 0xA9B4BF,
                    accent: [0xF0A868, 0xB5642A], outlineWidth: 3.6, lineWidth: 1.6,
                    shading: .across, shadow: 0.45))
        }
    }
}
