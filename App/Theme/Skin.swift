import SwiftUI

/// A complete look: a board, a style of pieces, and colors for the app around
/// them. Boards and pieces can also be mixed.
enum Skin: String, CaseIterable, Identifiable, Sendable {
    case heather, retro, futuristic, bricks, walnut, marble, glacier, atelier, ink, neon, clockwork

    /// The app's colors and board that go with a skin.
    struct Look {
        var background: Color
        var panel: Color
        var tint: Color
        var accent: Color
        var button: Color
        var titleDesign: Font.Design
        var board: Theme.Board
    }

    var id: Self { self }

    var title: String {
        switch self {
        case .heather: String(localized: "Heather")
        case .retro: String(localized: "Retro")
        case .futuristic: String(localized: "Futuristic")
        case .bricks: String(localized: "Bricks")
        case .walnut: String(localized: "Grand Walnut")
        case .marble: String(localized: "Marble & Gold")
        case .glacier: String(localized: "Glacier")
        case .atelier: String(localized: "Atelier")
        case .ink: String(localized: "Ink & Paper")
        case .neon: String(localized: "Neon Night")
        case .clockwork: String(localized: "Clockwork")
        }
    }

    var detail: String {
        switch self {
        case .heather: String(localized: "The original, soft and clear")
        case .retro: String(localized: "Pixels from the old family computer")
        case .futuristic: String(localized: "Hovering pieces with strips of light")
        case .bricks: String(localized: "Snapped together, stud by stud")
        case .walnut: String(localized: "Turned wood, like a tournament set")
        case .marble: String(localized: "Veined stone with gilded columns")
        case .glacier: String(localized: "Smooth, polished glass")
        case .atelier: String(localized: "Bold modern shapes")
        case .ink: String(localized: "Brushwork with a red seal")
        case .neon: String(localized: "Cut crystal that glows in the dark")
        case .clockwork: String(localized: "Brass gears against steel")
        }
    }

    var pieceSet: PieceSet {
        switch self {
        case .heather: .heather
        case .retro: .retro
        case .futuristic: .futuristic
        case .bricks: .bricks
        case .walnut: .walnut
        case .marble: .marble
        case .glacier: .glacier
        case .atelier: .atelier
        case .ink: .ink
        case .neon: .neon
        case .clockwork: .clockwork
        }
    }
}
