import GameCore
import SwiftUI

/// A game on screen, between two people or against the computer.
@MainActor
@Observable
final class GameSession<Position: CoachedPosition> {
    typealias Move = Position.Move

    private(set) var game: Game<Position>
    let board: BoardModel<Position>
    let opponent: ComputerOpponent?
    /// Set when the game counts toward the rating. Ranked games have no undo,
    /// hints, or restart.
    let ranked: RankedMatch?
    /// What a finished ranked game did to the rating.
    private(set) var rankedResult: RankedResult?
    private(set) var hint: Hint<Move>?
    private(set) var isFindingHint = false
    private(set) var isThinking = false
    private(set) var saveFailed = false

    @ObservationIgnored private let saves: SavedGames
    @ObservationIgnored private let settings: AppSettings
    @ObservationIgnored private let campaign: CampaignTracker?
    @ObservationIgnored private var thinking: Task<Void, Never>?
    @ObservationIgnored private var hinting: Task<Void, Never>?

    init(
        _ game: Game<Position> = Game(), against opponent: ComputerOpponent? = nil,
        ranked: RankedMatch? = nil, campaign: CampaignTracker? = nil,
        saves: SavedGames, settings: AppSettings
    ) {
        self.game = game
        self.opponent = opponent
        self.ranked = ranked
        self.campaign = campaign
        self.saves = saves
        self.settings = settings
        let bottom = opponent?.side.opponent ?? (settings.turnsBoard ? game.position.sideToMove : .first)
        board = BoardModel(game.position, lastMove: game.moves.last, bottomSide: bottom)
        board.onMove = { [weak self] in self?.play($0) }
        gameChanged()
    }

    // MARK: What the screen shows

    var kind: GameKind { Position.kind }
    var isComputersTurn: Bool { !game.isOver && game.position.sideToMove == opponent?.side }

    /// The player who resigns when the button is tapped.
    var resigningSide: Side { opponent?.side.opponent ?? game.position.sideToMove }

    var status: String {
        if let outcome = game.outcome { return outcome.title(in: kind) }
        let player = kind.name(of: game.position.sideToMove)
        if isThinking { return String(localized: "\(player) is thinking") }
        if game.position.checkedKing != nil { return String(localized: "\(player) is in check") }
        if board.mustJump { return String(localized: "\(player) must jump") }
        return String(localized: "\(player) to move")
    }

    /// Undo needs a move by this device's player to take back.
    var canUndo: Bool {
        guard ranked == nil else { return false }
        guard let opponent else { return game.canUndo }
        if game.resignedBy != nil { return true }
        let start = game.start.sideToMove
        return game.moves.indices.contains { ($0.isMultiple(of: 2) ? start : start.opponent) != opponent.side }
    }

    // MARK: Changing the game

    func undo() {
        guard canUndo else { return }
        stopWork()
        // Partway through a jump, undo takes back only the unfinished jump.
        if board.clearSelection() { return }
        let resigned = game.resignedBy != nil
        let move = resigned ? nil : game.moves.last
        guard game.undo() else { return }
        // Against the computer, go back to the player's own turn.
        while !resigned, game.position.sideToMove == opponent?.side, game.undo() {}
        board.show(game.position, lastMove: game.moves.last, takingBack: move)
        gameChanged()
        turnBoard()
    }

    func resign() {
        stopWork()
        board.clearSelection()
        guard (try? game.resign(resigningSide)) != nil else { return }
        gameChanged()
    }

    func restart() {
        guard ranked == nil else { return }
        stopWork()
        game.restart()
        board.show(game.position)
        gameChanged()
        turnBoard()
    }

    /// Turns the board to match the setting, which applies only to two players.
    func turnBoard() {
        if opponent == nil { board.turn(to: settings.turnsBoard ? game.position.sideToMove : .first) }
    }

    /// Stops the computer when the game leaves the screen.
    func pause() {
        stopWork()
    }

    func resume() {
        if thinking == nil, isComputersTurn { think() }
    }

    private func play(_ move: Move) {
        do {
            try game.play(move)
        } catch {
            assertionFailure("The board offered an illegal move: \(error)")
            return
        }
        stopWork()
        let text = board.position.plainText(for: move)
        let turns = opponent == nil && settings.turnsBoard && !game.isOver
        board.play(move, thenTurnTo: turns ? game.position.sideToMove : nil)
        gameChanged()
        let mover = kind.name(of: game.position.sideToMove.opponent)
        AccessibilityNotification.Announcement("\(mover): \(text). \(status)").post()
    }

    private func gameChanged() {
        // The rating is saved before the game, and each game counts only once, so
        // closing the app at any moment can neither lose nor repeat a result.
        if let ranked, let opponent, let outcome = game.outcome,
           let result = campaign?.finish(
               ranked, in: kind, against: opponent.level, score: MatchScore(outcome, for: opponent.side.opponent)) {
            withCalmAnimation(.snappy) { rankedResult = result }
        }
        saveFailed = !saves.save(game, against: opponent, ranked: ranked)
        board.isLocked = game.isOver || isComputersTurn
        if isComputersTurn { think() }
    }

    // MARK: The computer

    private func think() {
        guard let opponent else { return }
        isThinking = true
        let game = game
        thinking = Task {
            // A short pause lets the player see their own move land.
            async let pause: ()? = try? Task.sleep(for: .milliseconds(700))
            let move = await ComputerPlayer(level: opponent.level).move(in: game)
            _ = await pause
            guard !Task.isCancelled, let move else { return }
            thinking = nil
            isThinking = false
            play(move)
        }
    }

    // MARK: The coach

    func showHint() {
        guard ranked == nil, !isFindingHint, !game.isOver, !isComputersTurn else { return }
        board.clearSelection()
        isFindingHint = true
        let game = game
        hinting = Task {
            let found = await Coach.hint(for: game)
            guard !Task.isCancelled else { return }
            isFindingHint = false
            guard let found else { return }
            withCalmAnimation(.snappy) { hint = found }
            board.arrow = found.move
            AccessibilityNotification.Announcement(hintText ?? "").post()
        }
    }

    func dismissHint() {
        withCalmAnimation(.snappy) { hint = nil }
        board.arrow = nil
    }

    var hintTitle: String? {
        hint.map { game.position.plainText(for: $0.move) }
    }

    private var hintText: String? {
        guard let hint, let hintTitle else { return nil }
        return "\(hintTitle). \(hint.explanation)"
    }

    private func stopWork() {
        thinking?.cancel()
        thinking = nil
        isThinking = false
        hinting?.cancel()
        hinting = nil
        isFindingHint = false
        hint = nil
        board.arrow = nil
    }
}

extension GameSession: Hashable {
    nonisolated static func == (a: GameSession, b: GameSession) -> Bool { a === b }

    nonisolated func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}
