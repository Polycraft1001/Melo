import Foundation
import Testing
@testable import Melo

@MainActor
struct PlaybackSessionTests {
    private func makeStore() -> PlaybackSessionStore {
        PlaybackSessionStore(directory: FileManager.default.temporaryDirectory.appending(path: "melo-\(UUID())"),
                             defaults: UserDefaults(suiteName: "melo.test.\(UUID())")!)
    }

    /// The latency keeps every load pending: no network, no audio.
    private func makePlayer(_ store: PlaybackSessionStore) -> PlayerService {
        let player = PlayerService(source: MockMusicSource(latency: .seconds(60)))
        player.sessionStore = store
        return player
    }

    @Test func queueAndPositionComeBackPaused() {
        let store = makeStore()
        let first = makePlayer(store)
        first.play(PreviewData.tracks, startAt: 1)
        first.seek(to: 10)

        let second = makePlayer(store)
        second.restoreSession()
        #expect(second.status == .paused)
        #expect(second.currentTrack?.id == PreviewData.tracks[1].id)
        #expect(second.currentTime == 10)
        #expect(second.queue.items.count == PreviewData.tracks.count)
        second.resume()
        #expect(second.status == .loading)
        #expect(second.currentTime == 10)
        first.stop()
        second.stop()
    }

    @Test func stoppingForgetsTheSession() {
        let store = makeStore()
        let player = makePlayer(store)
        player.play(PreviewData.tracks)
        player.stop()
        #expect(store.load() == nil)
    }

    @Test func removalCanBeUndone() {
        let player = makePlayer(makeStore())
        defer { player.stop() }
        player.play(PreviewData.tracks)
        let before = player.queue.items
        player.removeFromQueue(Set(player.queue.upcoming.map(\.id)))
        #expect(player.queue.upcoming.isEmpty)
        player.undoRemoval()
        #expect(player.queue.items == before)
        #expect(player.lastRemoval == nil)
    }
}

struct SleepFadeTests {
    @Test func soundFallsOverTheLastSeconds() {
        let start = Date(timeIntervalSince1970: 0)
        let timer = SleepTimer(choice: .minutes(1), start: start)
        #expect(timer.fadeFactor(now: start) == 1)
        #expect(timer.fadeFactor(now: start.addingTimeInterval(50)) == 0.5)
        #expect(timer.fadeFactor(now: start.addingTimeInterval(70)) == 0)
        #expect(SleepTimer(choice: .endOfTrack, start: start).fadeFactor(now: start) == 1)
    }
}
