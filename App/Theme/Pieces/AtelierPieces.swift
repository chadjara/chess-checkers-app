/// Bold, flat geometry.
extension PieceSet {
    static let atelier = PieceSet(
        pawn: AtelierPieces.pawn,
        knight: AtelierPieces.knight,
        bishop: AtelierPieces.bishop,
        rook: AtelierPieces.rook,
        queen: AtelierPieces.queen,
        king: AtelierPieces.king,
        checker: AtelierPieces.checker,
        crownedChecker: AtelierPieces.crownedChecker)
}

private enum AtelierPieces {
    static let pawn: [ArtworkLayer] = [
        .body("M30 82 C30 71 39 62 50 62 C61 62 70 71 70 82 Z"),
        .body("M50 30 C58.3 30 65 36.7 65 45 C65 53.3 58.3 60 50 60 C41.7 60 35 53.3 35 45 C35 36.7 41.7 30 50 30 Z"),
        .accent("M50 39 C53.3 39 56 41.7 56 45 C56 48.3 53.3 51 50 51 C46.7 51 44 48.3 44 45 C44 41.7 46.7 39 50 39 Z"),
        .body("M24 82 L76 82 L76 92 L24 92 Z"),
    ]
    static let knight: [ArtworkLayer] = [
        .body("M34 82 C34 62 44 54 52 48 L24 48 L24 38 C24 24 34 14 50 14 C66 14 74 28 74 46 L74 82 Z"),
        .body("M42 20 L42 6 L56 20 Z"),
        .accent("M56 48 C56 62 58 70 74 82 L74 46 C74 38 72 30 68 25 C60 30 56 38 56 48 Z"),
        .line("M42 28.6 C43.3 28.6 44.4 29.7 44.4 31 C44.4 32.3 43.3 33.4 42 33.4 C40.7 33.4 39.6 32.3 39.6 31 C39.6 29.7 40.7 28.6 42 28.6 Z"),
        .body("M24 82 L76 82 L76 92 L24 92 Z"),
    ]
    static let bishop: [ArtworkLayer] = [
        .body("M50 30 L70 82 L30 82 Z"),
        .body("M50 10 C64 20 68 34 50 48 C32 34 36 20 50 10 Z"),
        .accent("M50 20 C56 26 57 33 50 39 C43 33 44 26 50 20 Z"),
        .body("M24 82 L76 82 L76 92 L24 92 Z"),
    ]
    static let rook: [ArtworkLayer] = [
        .body("M32 42 L68 42 L68 82 L32 82 Z"),
        .body("M26 20 L39 20 L39 42 L26 42 Z"),
        .body("M61 20 L74 20 L74 42 L61 42 Z"),
        .body("M43.5 20 L56.5 20 L56.5 42 L43.5 42 Z"),
        .body("M26 32 L74 32 L74 43 L26 43 Z"),
        .accent("M43.5 54 L56.5 54 L56.5 82 L43.5 82 Z"),
        .body("M24 82 L76 82 L76 92 L24 92 Z"),
    ]
    static let queen: [ArtworkLayer] = [
        .body("M40 48 L60 48 L70 82 L30 82 Z"),
        .body("M20 22 C38 22 50 34 50 52 C32 52 20 40 20 22 Z"),
        .body("M80 22 C62 22 50 34 50 52 C68 52 80 40 80 22 Z"),
        .body("M50 11 C55.5 11 60 15.5 60 21 C60 26.5 55.5 31 50 31 C44.5 31 40 26.5 40 21 C40 15.5 44.5 11 50 11 Z"),
        .accent("M50 16.4 C52.5 16.4 54.6 18.5 54.6 21 C54.6 23.5 52.5 25.6 50 25.6 C47.5 25.6 45.4 23.5 45.4 21 C45.4 18.5 47.5 16.4 50 16.4 Z"),
        .body("M24 82 L76 82 L76 92 L24 92 Z"),
    ]
    static let king: [ArtworkLayer] = [
        .body("M40 50 L60 50 L70 82 L30 82 Z"),
        .body("M26 30 L74 30 L74 52 L26 52 Z"),
        .body("M44.5 7 L55.5 7 L55.5 31 L44.5 31 Z"),
        .body("M37 13 L63 13 L63 23 L37 23 Z"),
        .accent("M26 38 L74 38 L74 44 L26 44 Z"),
        .body("M24 82 L76 82 L76 92 L24 92 Z"),
    ]
    static let checker: [ArtworkLayer] = [
        .body("M50 12 C71 12 88 29 88 50 C88 71 71 88 50 88 C29 88 12 71 12 50 C12 29 29 12 50 12 Z"),
        .accent("M50 12 C71 12 88 29 88 50 C88 71 71 88 50 88 Z"),
        .body("M50 33 C59.4 33 67 40.6 67 50 C67 59.4 59.4 67 50 67 C40.6 67 33 59.4 33 50 C33 40.6 40.6 33 50 33 Z"),
    ]
    static let crownedChecker: [ArtworkLayer] = [
        .body("M50 12 C71 12 88 29 88 50 C88 71 71 88 50 88 C29 88 12 71 12 50 C12 29 29 12 50 12 Z"),
        .accent("M27 34 L41 48 L50 28 L59 48 L73 34 L68 58 L32 58 Z"),
        .accent("M32 62 L68 62 L68 68.5 L32 68.5 Z"),
    ]
}
