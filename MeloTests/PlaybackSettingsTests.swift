import Foundation
import Testing
@testable import Melo

struct PlaybackSettingsTests {
    @Test func normalisationOnlyQuietsLoudTracks() {
 #expect(PlaybackSettings.normalizationGain(loudnessDB: nil) == 1)
 #expect(PlaybackSettings.normalizationGain(loudnessDB: -3) == 1)
 #expect(abs(PlaybackSettings.normalizationGain(loudnessDB: 6) - 0.501) < 0.01)
 #expect(PlaybackSettings.normalizationGain(loudnessDB: 40) == 0.25)
    }

    @Test func fadeRisesAndFalls() {
 #expect(PlaybackSettings.fadeFactor(time: 50, duration: 200, fade: 0) == 1)
 #expect(PlaybackSettings.fadeFactor(time: 0, duration: 200, fade: 4) == 0)
 #expect(PlaybackSettings.fadeFactor(time: 2, duration: 200, fade: 4) == 0.5)
 #expect(PlaybackSettings.fadeFactor(time: 100, duration: 200, fade: 4) == 1)
        #expect(PlaybackSettings.fadeFactor(time: 199, duration: 200, fade: 4) == 0.25)
        // A 9 s track uses at most 3 s of fade on each side.
 #expect(PlaybackSettings.fadeFactor(time: 3, duration: 9, fade: 12) == 1)
    }

    @MainActor @Test func settingsPersist() {
 let defaults = UserDefaults(suiteName: "melo.test.\(UUID())")!
 let settings = PlaybackSettings(defaults: defaults)
        #expect(settings.normalizeVolume && settings.fadeDuration == 0)
 settings.normalizeVolume = false
 settings.fadeDuration = 6
 let reloaded = PlaybackSettings(defaults: defaults)
        #expect(!reloaded.normalizeVolume && reloaded.fadeDuration == 6)
    }

    @Test func loudnessFromAudioConfig() {
 #expect(InnerTubeStreamResolver.loudness(audioConfig: ["loudnessDb": 1.04]) == 1.04)
 let fromLKFS = InnerTubeStreamResolver.loudness(audioConfig: ["trackAbsoluteLoudnessLkfs": -12.96, "loudnessTargetLkfs": -14])
 #expect(abs((fromLKFS ?? 0) - 1.04) < 0.001)
        #expect(InnerTubeStreamResolver.loudness(audioConfig: nil) == nil)
    }

    @MainActor @Test func offlineStoreTracksStatesWithoutSession() {
        let store = OfflineStore(source: MockMusicSource(), defaults: UserDefaults(suiteName: "melo.test.\(UUID())")!, startSession: false)
 #expect(store.state(of: "x") == .none)
 store.download([PreviewData.tracks[0]])
        #expect(store.state(of: PreviewData.tracks[0].id) == .queued)
        store.remove([PreviewData.tracks[0].id])
 #expect(store.state(of: PreviewData.tracks[0].id) == .none)
        #expect(store.localURL(for: "x") == nil)
    }
}

struct LiveActivityTests {
    private func state(_ title: String = "A", playing: Bool = true, startedAt: Date) -> NowPlayingAttributes.ContentState {
 .init(title: title, artist: "X", isPlaying: playing, startedAt: startedAt, elapsed: 0, duration: 200)
    }

    @Test func onlyVisibleChangesTriggerAnUpdate() {
        let t = Date(timeIntervalSince1970: 1_000)
        #expect(LiveActivityController.isMeaningfulChange(from: nil, to: state(startedAt: t)))
        #expect(!LiveActivityController.isMeaningfulChange(from: state(startedAt: t), to: state(startedAt: t.addingTimeInterval(1))))
        #expect(LiveActivityController.isMeaningfulChange(from: state(startedAt: t), to: state(startedAt: t.addingTimeInterval(10))))
 #expect(LiveActivityController.isMeaningfulChange(from: state(startedAt: t), to: state(playing: false, startedAt: t)))
        #expect(LiveActivityController.isMeaningfulChange(from: state(startedAt: t), to: state("B", startedAt: t)))
    }
}
