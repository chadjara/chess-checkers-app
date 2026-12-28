import SwiftUI

/// The player's choices, kept on this device.
@MainActor
@Observable
final class AppSettings {
    enum Appearance: String, CaseIterable, Identifiable {
        case system, light, dark
        var id: Self { self }

        var title: String {
            switch self {
            case .system: String(localized: "System")
            case .light: String(localized: "Light")
            case .dark: String(localized: "Dark")
            }
        }

        var interfaceStyle: UIUserInterfaceStyle {
            switch self {
            case .system: .unspecified
            case .light: .light
            case .dark: .dark
            }
        }
    }

    var appearance: Appearance { didSet { store.set(appearance.rawValue, forKey: Key.appearance) } }
    var board: Skin { didSet { store.set(board.rawValue, forKey: Key.board) } }
    var pieces: Skin { didSet { store.set(pieces.rawValue, forKey: Key.pieces) } }
    /// Shows the light bulb button in games.
    var coach: Bool { didSet { store.set(coach, forKey: Key.coach) } }
    /// Marks where a selected piece can go.
    var showsLegalMoves: Bool { didSet { store.set(showsLegalMoves, forKey: Key.legalMoves) } }
    /// Turns the board toward the next player when two people share it.
    var turnsBoard: Bool { didSet { store.set(turnsBoard, forKey: Key.turnsBoard) } }

    private enum Key {
        static let appearance = "appearance"
        static let board = "board"
        static let pieces = "pieces"
        static let coach = "coach"
        static let legalMoves = "showsLegalMoves"
        static let turnsBoard = "turnsBoardAfterEachMove"
        static let all = [appearance, board, pieces, coach, legalMoves, turnsBoard]
    }

    @ObservationIgnored private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
        appearance = store.string(forKey: Key.appearance).flatMap(Appearance.init) ?? .system
        board = store.string(forKey: Key.board).flatMap(Skin.init) ?? .heather
        pieces = store.string(forKey: Key.pieces).flatMap(Skin.init) ?? .heather
        coach = store.object(forKey: Key.coach) as? Bool ?? true
        showsLegalMoves = store.object(forKey: Key.legalMoves) as? Bool ?? true
        turnsBoard = store.bool(forKey: Key.turnsBoard)
    }

    /// Forgets every choice, including the last new-game setup.
    static func reset(_ store: UserDefaults = .standard) {
        for key in Key.all + ["lastOpponent", "lastLevel", "puzzleGame", "campaignGame"] { store.removeObject(forKey: key) }
    }

    /// The name of the current look, or of both parts of a mix.
    var lookTitle: String {
        board == pieces ? board.title : String(localized: "\(board.title) with \(pieces.title) pieces")
    }

    var theme: Theme { Theme(board: board, pieces: pieces) }
}
