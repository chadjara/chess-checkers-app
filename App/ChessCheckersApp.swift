import SwiftUI

@main
struct ChessCheckersApp: App {
    private let saves = SavedGames.standard
    @State private var settings: AppSettings
    @State private var progress: ProgressTracker

    init() {
        #if DEBUG
        SavedGames.standard.replaceForTesting()
        #endif
        _settings = State(initialValue: AppSettings())
        _progress = State(initialValue: ProgressTracker())
    }

    var body: some Scene {
        WindowGroup {
            HomeView(saves: saves)
                .environment(settings)
                .environment(progress)
                .environment(\.theme, settings.theme)
                .background(WindowAppearance(style: settings.appearance.interfaceStyle))
        }
    }
}
