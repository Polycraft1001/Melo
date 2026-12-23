import SwiftUI

/// Work done while the app is open, apart from what the screens need.
struct LaunchTasks: ViewModifier {
    @Environment(AppEnvironment.self) private var environment
    @Environment(OfflineStore.self) private var offline

    func body(content: Content) -> some View {
        content
            .task { await FollowedArtists.shared.refresh(source: environment.source) }
            .task(id: offline.downloadedIDs.count) {
                await OfflineLyrics.shared.sync(downloadedIDs: Set(offline.downloadedIDs), tracks: Array(offline.tracks.values))
            }
    }
}
