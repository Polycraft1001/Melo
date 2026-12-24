import SwiftUI
import SwiftData
import Observation

/// Dependency container created once at launch and injected in the environment.
@MainActor
@Observable
final class AppEnvironment {
    /// Environment of the running app, for Siri and Shortcuts. Nil in previews and tests.
    @ObservationIgnored private(set) static weak var current: AppEnvironment?

    let source: any MusicSourceService
    let container: ModelContainer
    let library: LibraryRepository
    let appearance: AppearanceSettings
    let player: PlayerService
    let playback: PlaybackSettings
    let offline: OfflineStore
    let playerViewModel: PlayerViewModel
    let searchViewModel: SearchViewModel
    let libraryViewModel: LibraryViewModel
    let homeViewModel: HomeViewModel

    /// True when the database could not be opened: the library shown is empty and lost on exit.
    /// `RootView` warns the user, then sets it back to false.
    var showsStorageWarning = false

    /// Shown once, then from the About screen.
    var hasAcceptedDisclaimer: Bool {
        didSet { UserDefaults.standard.set(hasAcceptedDisclaimer, forKey: "disclaimer.accepted") }
    }

    init(source: any MusicSourceService, container: ModelContainer,
         appearance: AppearanceSettings = AppearanceSettings(),
         playback: PlaybackSettings = PlaybackSettings()) {
        self.source = source
        self.container = container
        self.appearance = appearance
        library = LibraryRepository(context: container.mainContext)
        self.playback = playback
        player = PlayerService(source: source, settings: playback)
        // No background session in previews and tests.
        let isLive = !(ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
            || NSClassFromString("XCTestCase") != nil || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil)
        offline = OfflineStore(source: source, defaults: isLive ? .standard : UserDefaults(suiteName: "melo.preview")!,
                               startSession: isLive)
        player.offline = offline
        // A station goes to the favourite stations, not to the liked songs.
        player.isLiked = { [weak library] in
            $0.isLive ? RadioStore.shared.isFavorite($0) : library?.isFavorite($0.id) ?? false
        }
        player.onToggleLike = { [weak library] in
            if $0.isLive { RadioStore.shared.toggle($0) } else { library?.toggleFavorite($0) }
        }
        // Buttons of the Live Activity (lock screen, Dynamic Island).
        MeloCommandBridge.isLoading = { [weak player] in
            if case .loading = player?.status { true } else { false }
        }
        if isLive {
            // The group may have just become available: send the theme and the history again.
            SharedTheme.save(appearance.skin.rawValue)
            player.seedWidgets(with: library.history.prefix(50).map(\.track))
            player.sessionStore = PlaybackSessionStore()
            player.restoreSession()
            player.onTrackListened = { ListenBrainzStore.shared.record($0, startedAt: $1) }
        }
        MeloCommandBridge.handler = { [weak player, weak library] command in
            switch command {
            case .togglePlayPause:
                // App relaunched by the widget without a saved queue: resume the last track.
                if player?.currentTrack == nil, let last = library?.history.first?.track {
                    player?.play(last)
                } else {
                    player?.togglePlayPause()
                }
            case .previous: player?.previous()
            case .play(let id):
                if let track = library?.history.first(where: { $0.trackID == id })?.track {
                    player?.play(track)
                } else if RadioID.isRadio(id), let recent = WidgetRecent.load().first(where: { $0.id == id }) {
                    // Stations are not in the history.
                    let station = RadioRegistry.shared.station(id: RadioID.unwrap(id))
                    player?.play(station?.track ?? Track(id: id, title: recent.title, artistName: recent.artist))
                }
            case .next: player?.next()
            }
        }
        playerViewModel = PlayerViewModel(service: player, library: library, appearance: appearance)
        searchViewModel = SearchViewModel(source: source)
        libraryViewModel = LibraryViewModel(library: library)
        homeViewModel = HomeViewModel(library: library, source: source)
        hasAcceptedDisclaimer = UserDefaults.standard.bool(forKey: "disclaimer.accepted")
    }

    /// Real app.
    static func live() -> AppEnvironment {
        let container: ModelContainer
        var isTemporary = false
        do {
            container = try MeloSchema.makeContainer()
        } catch {
            // Corrupted store: keep the app usable rather than crashing at launch.
            print("[Storage] Falling back to in-memory store: \(error)")
            container = try! MeloSchema.makeContainer(inMemory: true)
            isTemporary = true
        }
        // Read the account of the server and the favourite stations before the last queue is restored.
        _ = ServerStore.shared
        _ = RadioStore.shared
        let source = RadioAwareMusicSource(
            base: LocalAwareMusicSource(base: ServerAwareMusicSource(base: YouTubeMusicSource())))
        let environment = AppEnvironment(source: source, container: container)
        environment.showsStorageWarning = isTemporary
        current = environment
        return environment
    }

    /// SwiftUI previews: offline source, in-memory store with sample data.
    static func preview(withSampleData: Bool = true) -> AppEnvironment {
        let environment = AppEnvironment(source: MockMusicSource(latency: .milliseconds(300)),
                                         container: try! MeloSchema.makeContainer(inMemory: true),
                                         appearance: AppearanceSettings(defaults: UserDefaults(suiteName: "melo.preview")!),
                                         playback: PlaybackSettings(defaults: UserDefaults(suiteName: "melo.preview")!))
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
