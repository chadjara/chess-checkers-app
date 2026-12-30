import GameCore
import SwiftUI

/// One shape in a piece drawing, on a 100 by 100 canvas.
struct ArtworkLayer {
    enum Role {
        /// Part of the silhouette, filled with the piece's own color.
        case body
        /// A thin detail drawn in the outline color.
        case line
        /// A filled detail in the accent color.
        case accent
        /// A reflection, or an edge that catches the light.
        case shine
        /// An edge that faces away from the light.
        case shade
        /// A filled detail in the color of the lines.
        case ink
    }

    let role: Role
    let path: Path

    static func body(_ outline: String) -> ArtworkLayer {
        ArtworkLayer(role: .body, path: Path(outline: outline))
    }

    static func line(_ outline: String) -> ArtworkLayer {
        ArtworkLayer(role: .line, path: Path(outline: outline))
    }

    static func accent(_ outline: String) -> ArtworkLayer {
        ArtworkLayer(role: .accent, path: Path(outline: outline))
    }

    static func shine(_ outline: String) -> ArtworkLayer {
        ArtworkLayer(role: .shine, path: Path(outline: outline))
    }

    static func shade(_ outline: String) -> ArtworkLayer {
        ArtworkLayer(role: .shade, path: Path(outline: outline))
    }

    static func ink(_ outline: String) -> ArtworkLayer {
        ArtworkLayer(role: .ink, path: Path(outline: outline))
    }

    static func disc(_ role: Role, x: Double, y: Double, radius: Double) -> ArtworkLayer {
        let box = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
        return ArtworkLayer(role: role, path: Path(ellipseIn: box))
    }
}

/// The drawings for one style of pieces. Layers are painted in order. All of
/// them are original.
struct PieceSet {
    var pawn, knight, bishop, rook, queen, king, checker, crownedChecker: [ArtworkLayer]

    subscript(_ shape: PieceShape) -> [ArtworkLayer] {
        switch shape {
        case .pawn: pawn
        case .knight: knight
        case .bishop: bishop
        case .rook: rook
        case .queen: queen
        case .king: king
        case .checker: checker
        case .crownedChecker: crownedChecker
        }
    }
}

extension Path {
    /// Reads a small part of the SVG path language: absolute M, L, C, and Z,
    /// with every number separated by spaces.
    init(outline: String) {
        self.init()
        var numbers: [Double] = []
        var command: Character?

        func finish(_ path: inout Path) {
            func point(_ index: Int) -> CGPoint {
                CGPoint(x: numbers[index], y: numbers[index + 1])
            }
            switch (command, numbers.count) {
            case ("M", 2): path.move(to: point(0))
            case ("L", 2): path.addLine(to: point(0))
            case ("C", 6): path.addCurve(to: point(4), control1: point(0), control2: point(2))
            case ("Z", 0): path.closeSubpath()
            case (nil, 0): break
            default: assertionFailure("Bad piece outline: \(outline)")
            }
            numbers = []
        }

        for word in outline.split(separator: " ") {
            var rest = word
            if let letter = word.first, letter.isLetter {
                finish(&self)
                command = letter
                rest = word.dropFirst()
            }
            if let number = Double(rest) { numbers.append(number) }
        }
        finish(&self)
    }
}
