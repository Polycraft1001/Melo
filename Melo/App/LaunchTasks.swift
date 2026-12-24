import SwiftUI

/// Work done while the app is open, apart from what the screens need.
struct LaunchTasks: ViewModifier {
    @Environment(AppEnvironment.self) private var environment
    @Environment(OfflineStore.self) private var offline
    @Environment(LibraryRepository.self) private var library
    @Environment(AppearanceSettings.self) private var appearance
    @Environment(\.scenePhase) private var scenePhase

    /// Changes when a playlist kept offline is chosen, or receives or loses tracks.
    private var autoDownloadKey: [String] {
        library.playlists.filter(\.autoDownload).map { "\($0.playlistID)|\($0.updatedAt.timeIntervalSince1970)" }.sorted()
    }

    func body(content: Content) -> some View {
        content
            .task { await FollowedArtists.shared.refresh(source: environment.source) }
            .task(id: offline.downloadedIDs.count) {
                await OfflineLyrics.shared.sync(downloadedIDs: Set(offline.downloadedIDs), tracks: Array(offline.tracks.values))
            }
            .task(id: autoDownloadKey) {
                let tracks = library.playlists.filter(\.autoDownload).flatMap(\.tracks)
                // Failed downloads are left to the user (downloads screen).
                offline.download(tracks.filter { $0.isDownloadable && offline.state(of: $0.id) == .none })
            }
            // Siri knows the playlists by name.
            .task(id: library.playlists.map(\.name)) { MeloShortcuts.updateAppShortcutParameters() }
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                while !Task.isCancelled {
                    AutoTheme.applyIfNeeded(to: appearance)
                    try? await Task.sleep(for: .seconds(60))
                }
            }
    }
}
