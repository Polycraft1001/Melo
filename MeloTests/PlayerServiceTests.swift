import Foundation
import Testing
@testable import Melo

/// Transport commands sent while a track is still being resolved.
@MainActor
struct PlayerServiceTests {
    /// The latency keeps every load pending for the whole test: no network, no audio.
    private func makeLoadingPlayer() -> PlayerService {
        let player = PlayerService(source: MockMusicSource(latency: .seconds(60)))
        player.play([PreviewData.tracks[0]])
        return player
    }

    @Test func toggleDuringLoadingPausesThenLoadsAgain() {
        let player = makeLoadingPlayer()
        defer { player.stop() }
        #expect(player.status == .loading)
        player.togglePlayPause()
        #expect(player.status == .paused)
        // Nothing is loaded: resuming must start a new load, not play the previous item.
        player.togglePlayPause()
        #expect(player.status == .loading)
    }

    @Test func seekDuringLoadingIsKeptAfterPause() {
        let player = makeLoadingPlayer()
        defer { player.stop() }
        player.seek(to: 10)
        player.pause()
        player.resume()
        #expect(player.status == .loading)
        #expect(player.currentTime == 10)
    }
}

@MainActor
struct OfflineLoudnessTests {
    @Test func loudnessIsReadThenForgottenWithTheDownload() {
        let defaults = UserDefaults(suiteName: "melo.test.\(UUID())")!
        defaults.set(["x": 6.5], forKey: OfflineStore.loudnessKey)
        let store = OfflineStore(source: MockMusicSource(), defaults: defaults, startSession: false)
        #expect(store.loudnessDB(for: "x") == 6.5)
        store.remove(["x"])
        #expect(store.loudnessDB(for: "x") == nil)
    }
}
