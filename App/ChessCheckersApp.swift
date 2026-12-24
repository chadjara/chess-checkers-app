import SwiftUI

@main
struct ChessCheckersApp: App {
    private let saves = SavedGames.standard
    @State private var settings: AppSettings
    @State private var progress: ProgressTracker
    @State private var campaign: CampaignTracker

    init() {
        #if DEBUG
        SavedGames.standard.replaceForTesting()
        #endif
        _settings = State(initialValue: AppSettings())
        _progress = State(initialValue: ProgressTracker())
        _campaign = State(initialValue: CampaignTracker())
    }

    var body: some Scene {
        WindowGroup {
            HomeView(saves: saves)
                .environment(settings)
                .environment(progress)
                .environment(campaign)
                .environment(\.theme, settings.theme)
                .background(WindowAppearance(style: settings.appearance.interfaceStyle))
        }
    }
}
