import Foundation
import Testing
@testable import Melo

/// Without a session, requested downloads stay queued: no network needed.
@MainActor
struct OfflineStoreTests {
    private func makeStore(_ defaults: UserDefaults = UserDefaults(suiteName: "melo.test.\(UUID())")!) -> OfflineStore {
        OfflineStore(source: MockMusicSource(), defaults: defaults, startSession: false)
    }

    @Test func queuedDownloadCanBeCancelled() {
        let store = makeStore()
        let track = PreviewData.tracks[0]
        store.download([track])
        #expect(store.state(of: track.id) == .queued)
        #expect(store.tracks[track.id] == track)
        store.cancel([track.id])
        #expect(store.state(of: track.id) == .none)
        #expect(store.tracks.isEmpty)
    }

    @Test func removeAllForgetsEverything() {
        let store = makeStore()
        store.download(PreviewData.tracks)
        store.removeAll()
        #expect(store.states.isEmpty)
        #expect(store.diskUsage() == 0)
    }

    @Test func wifiOnlyIsPersisted() {
        let defaults = UserDefaults(suiteName: "melo.test.\(UUID())")!
        let store = makeStore(defaults)
        #expect(!store.wifiOnly)
        store.wifiOnly = true
        #expect(makeStore(defaults).wifiOnly)
    }
}
