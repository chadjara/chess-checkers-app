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

    static func disc(_ role: Role, x: Double, y: Double, radius: Double) -> ArtworkLayer {
        let box = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
        return ArtworkLayer(role: role, path: Path(ellipseIn: box))
    }
}

/// The original Crownhead piece drawings. Every chess piece rises from the same
/// foot and wears the same brass collar; every crowned checker wears a crown.
enum PieceArtwork {
    static func layers(for shape: PieceShape) -> [ArtworkLayer] {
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

    private static let foot = ArtworkLayer.body(
        "M27 91 L73 91 C79 91 81 87 79 82 C77 76 72 73 65 72 L35 72 C28 73 23 76 21 82 C19 87 21 91 27 91 Z")

    private static let pawn: [ArtworkLayer] = [
        foot,
        .body("M43 48 L57 48 C57 59 61 67 66 73 L34 73 C39 67 43 59 43 48 Z"),
        .disc(.body, x: 50, y: 35, radius: 14),
        .accent("M39 48 L61 48 C65 48 65 54 61 54 L39 54 C35 54 35 48 39 48 Z"),
    ]

    private static let rook: [ArtworkLayer] = [
        foot,
        .body("M36 42 L64 42 L67 73 L33 73 Z"),
        .body("M27 18 L38 18 L38 26 L45 26 L45 18 L55 18 L55 26 L62 26 L62 18 L73 18 L73 35 C73 40 69 43 64 43 L36 43 C31 43 27 40 27 35 Z"),
        .accent("M34 43 L66 43 C70 43 70 49 66 49 L34 49 C30 49 30 43 34 43 Z"),
    ]

    private static let bishop: [ArtworkLayer] = [
        foot,
        .body("M43 54 L57 54 C57 62 61 68 66 73 L34 73 C39 68 43 62 43 54 Z"),
        .body("M50 15 C62 25 69 36 66 46 C65 51 61 55 57 57 L43 57 C39 55 35 51 34 46 C31 36 38 25 50 15 Z"),
        .disc(.body, x: 50, y: 13, radius: 5),
        .line("M56 27 L48 41"),
        .accent("M39 55 L61 55 C65 55 65 61 61 61 L39 61 C35 61 35 55 39 55 Z"),
    ]

    private static let knight: [ArtworkLayer] = [
        foot,
        .body("M33 73 C33 61 39 55 45 48 C39 49 35 51 31 55 C27 58 20 54 21 47 C22 41 28 37 32 31 C34 25 38 20 43 18 L43 9 C48 11 52 14 54 18 C69 22 77 36 75 54 C74 62 70 68 67 73 Z"),
        .line("M55 26 C64 32 68 42 66 55"),
        .disc(.accent, x: 42, y: 31, radius: 3.6),
        .accent("M36 63 L68 63 C72 63 72 69 68 69 L36 69 C32 69 32 63 36 63 Z"),
    ]

    private static let queen: [ArtworkLayer] = [
        foot,
        .body("M37 56 L63 56 L67 73 L33 73 Z"),
        .body("M20 28 L34 41 L36 19 L50 37 L64 19 L66 41 L80 28 L69 58 L31 58 Z"),
        .disc(.body, x: 19, y: 26, radius: 5),
        .disc(.body, x: 36, y: 17, radius: 5),
        .disc(.body, x: 64, y: 17, radius: 5),
        .disc(.body, x: 81, y: 26, radius: 5),
        .accent("M33 57 L67 57 C71 57 71 63 67 63 L33 63 C29 63 29 57 33 57 Z"),
    ]

    private static let king: [ArtworkLayer] = [
        foot,
        .body("M37 56 L63 56 L67 73 L33 73 Z"),
        .body("M50 34 C54 25 74 23 77 36 C79 46 72 51 68 58 L32 58 C28 51 21 46 23 36 C26 23 46 25 50 34 Z"),
        .body("M46 7 L54 7 L54 13 L60 13 L60 21 L54 21 L54 34 L46 34 L46 21 L40 21 L40 13 L46 13 Z"),
        .line("M50 35 L50 56"),
        .accent("M33 57 L67 57 C71 57 71 63 67 63 L33 63 C29 63 29 57 33 57 Z"),
    ]

    private static let checker: [ArtworkLayer] = [
        .disc(.body, x: 50, y: 50, radius: 38),
        .line("M50 21 C66 21 79 34 79 50 C79 66 66 79 50 79 C34 79 21 66 21 50 C21 34 34 21 50 21 Z"),
        .line("M50 35 C58 35 65 42 65 50 C65 58 58 65 50 65 C42 65 35 58 35 50 C35 42 42 35 50 35 Z"),
    ]

    private static let crownedChecker: [ArtworkLayer] = [
        .disc(.body, x: 50, y: 50, radius: 38),
        .line("M50 19 C67 19 81 33 81 50 C81 67 67 81 50 81 C33 81 19 67 19 50 C19 33 33 19 50 19 Z"),
        .accent("M29 38 L40 47 L50 32 L60 47 L71 38 L66 60 L34 60 Z"),
        .accent("M36 63 L64 63 C67 63 67 68 64 68 L36 68 C33 68 33 63 36 63 Z"),
    ]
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
