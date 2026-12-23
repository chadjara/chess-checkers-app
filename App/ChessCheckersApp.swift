import SwiftUI

@main
struct ChessCheckersApp: App {
    private let saves = SavedGames.standard

    init() {
        #if DEBUG
        saves.replaceForTesting()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            HomeView(saves: saves)
        }
    }
}
