import SwiftUI
import SwiftData
import Observation

/// Dependency container created once at launch and injected in the environment.
@MainActor
@Observable
final class AppEnvironment {
    let source: any MusicSourceService
    let container: ModelContainer
    let library: LibraryRepository
    let appearance: AppearanceSettings
    let player: PlayerService
    let playerViewModel: PlayerViewModel
    let searchViewModel: SearchViewModel
    let libraryViewModel: LibraryViewModel
    let homeViewModel: HomeViewModel

    /// Shown once, then from the About screen.
    var hasAcceptedDisclaimer: Bool {
 didSet { UserDefaults.standard.set(hasAcceptedDisclaimer, forKey: "disclaimer.accepted") }
    }

    init(source: any MusicSourceService, container: ModelContainer,
  appearance: AppearanceSettings = AppearanceSettings()) {
        self.source = source
        self.container = container
        self.appearance = appearance
        library = LibraryRepository(context: container.mainContext)
 player = PlayerService(source: source)
 playerViewModel = PlayerViewModel(service: player, library: library, appearance: appearance)
 searchViewModel = SearchViewModel(source: source)
 libraryViewModel = LibraryViewModel(library: library)
 homeViewModel = HomeViewModel(library: library, source: source)
 hasAcceptedDisclaimer = UserDefaults.standard.bool(forKey: "disclaimer.accepted")
    }

    /// Real app.
    static func live() -> AppEnvironment {
 let container: ModelContainer
        do {
     container = try MeloSchema.makeContainer()
 } catch {
     // Corrupted store: keep the app usable rather than crashing at launch.
     print("[Storage] Falling back to in-memory store: \(error)")
     container = try! MeloSchema.makeContainer(inMemory: true)
 }
        return AppEnvironment(source: YouTubeMusicSource(), container: container)
    }

    /// SwiftUI previews: offline source, in-memory store with sample data.
    static func preview(withSampleData: Bool = true) -> AppEnvironment {
 let environment = AppEnvironment(source: MockMusicSource(latency: .milliseconds(300)),
       container: try! MeloSchema.makeContainer(inMemory: true),
       appearance: AppearanceSettings(defaults: UserDefaults(suiteName: "melo.preview")!))
 environment.hasAcceptedDisclaimer = true
        if withSampleData {
     let library = environment.library
     PreviewData.tracks.prefix(2).forEach { library.setFavorite($0, true) }
     library.createPlaylist(named: "Soirée d'été", tracks: PreviewData.tracks)
     library.createPlaylist(named: "Focus", tracks: Array(PreviewData.tracks.prefix(2)))
     for (index, track) in PreviewData.tracks.enumerated() {
  library.recordPlay(track, at: .now.addingTimeInterval(Double(-index) * 3600))
     }
 }
 return environment
    }
}
