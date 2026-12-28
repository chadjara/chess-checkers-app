/// Faceted pieces with a glowing edge.
extension PieceSet {
    static let neon = PieceSet(
        pawn: NeonPieces.pawn,
        knight: NeonPieces.knight,
        bishop: NeonPieces.bishop,
        rook: NeonPieces.rook,
        queen: NeonPieces.queen,
        king: NeonPieces.king,
        checker: NeonPieces.checker,
        crownedChecker: NeonPieces.crownedChecker)
}

private enum NeonPieces {
    static let pawn: [ArtworkLayer] = [
        .body("M50 24 L62 33 L62 43 L56 49 L64 78 L36 78 L44 49 L38 43 L38 33 Z"),
        .line("M38 33 L50 41 L62 33 M50 41 L50 78"),
        .body("M64 76 L72 84 L72 92 L28 92 L28 84 L36 76 Z"),
    ]
    static let knight: [ArtworkLayer] = [
        .body("M44 8 L51 18 L64 25 L72 42 L69 60 L66 78 L34 78 L36 63 L49 49 L46 46 L33 54 L25 50 L24 42 L34 28 L42 19 Z"),
        .line("M51 18 L58 36 L52 58 L50 78 M58 36 L72 42 M34 28 L58 36 M58 36 L49 49"),
        .accent("M38 30 L43 29 L42 34 Z"),
        .body("M64 76 L72 84 L72 92 L28 92 L28 84 L36 76 Z"),
    ]
    static let bishop: [ArtworkLayer] = [
        .body("M50 8 L64 30 L58 47 L64 78 L36 78 L42 47 L36 30 Z"),
        .line("M36 30 L50 38 L64 30 M50 8 L50 24 M50 38 L50 78"),
        .body("M64 76 L72 84 L72 92 L28 92 L28 84 L36 76 Z"),
    ]
    static let rook: [ArtworkLayer] = [
        .body("M56 26 L56 17 L70 17 L70 36 L62 43 L65 78 L35 78 L38 43 L30 36 L30 17 L44 17 L44 26 Z"),
        .line("M30 36 L70 36 M42 43 L42 78 M58 43 L58 78"),
        .body("M64 76 L72 84 L72 92 L28 92 L28 84 L36 76 Z"),
    ]
    static let queen: [ArtworkLayer] = [
        .body("M50 10 L58 29 L70 15 L69 32 L82 26 L68 52 L64 78 L36 78 L32 52 L18 26 L31 32 L30 15 L42 29 Z"),
        .line("M32 52 L68 52 M50 10 L50 38 M18 26 L50 52 L82 26 M50 52 L50 78"),
        .body("M64 76 L72 84 L72 92 L28 92 L28 84 L36 76 Z"),
    ]
    static let king: [ArtworkLayer] = [
        .body("M46 5 L54 5 L54 12 L61 12 L61 20 L54 20 L54 27 L74 27 L80 38 L67 54 L64 78 L36 78 L33 54 L20 38 L26 27 L46 27 L46 20 L39 20 L39 12 L46 12 Z"),
        .line("M33 54 L67 54 M20 38 L50 54 L80 38 M50 27 L50 78"),
        .body("M64 76 L72 84 L72 92 L28 92 L28 84 L36 76 Z"),
    ]
    static let checker: [ArtworkLayer] = [
        .body("M86 64.9 L64.9 86 L35.1 86 L14 64.9 L14 35.1 L35.1 14 L64.9 14 L86 35.1 Z"),
        .line("M76.8 61.1 L61.1 76.8 L38.9 76.8 L23.2 61.1 L23.2 38.9 L38.9 23.2 L61.1 23.2 L76.8 38.9 Z"),
        .line("M61.1 54.6 L54.6 61.1 L45.4 61.1 L38.9 54.6 L38.9 45.4 L45.4 38.9 L54.6 38.9 L61.1 45.4 Z"),
        .line("M61.1 54.6 L76.8 61.1 M54.6 61.1 L61.1 76.8 M45.4 61.1 L38.9 76.8 M38.9 54.6 L23.2 61.1 M38.9 45.4 L23.2 38.9 M45.4 38.9 L38.9 23.2 M54.6 38.9 L61.1 23.2 M61.1 45.4 L76.8 38.9"),
    ]
    static let crownedChecker: [ArtworkLayer] = [
        .body("M86 64.9 L64.9 86 L35.1 86 L14 64.9 L14 35.1 L35.1 14 L64.9 14 L86 35.1 Z"),
        .line("M79.6 62.2 L62.2 79.6 L37.8 79.6 L20.4 62.2 L20.4 37.8 L37.8 20.4 L62.2 20.4 L79.6 37.8 Z"),
        .accent("M30 38 L41 47 L50 31 L59 47 L70 38 L65 58 L35 58 Z"),
        .accent("M35 62 L65 62 L65 66 L35 66 Z"),
    ]
}
