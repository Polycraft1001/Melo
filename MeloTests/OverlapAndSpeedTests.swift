import Foundation
import Testing
@testable import Melo

struct OverlapAndSpeedTests {
    @Test func overlapOnlyDuringTheFinalFade() {
        #expect(!PlaybackSettings.isInOverlap(time: 190, duration: 200, fade: 0))
        #expect(!PlaybackSettings.isInOverlap(time: 190, duration: 200, fade: 6))
        #expect(PlaybackSettings.isInOverlap(time: 195, duration: 200, fade: 6))
 // Too late: the normal change of track takes over.
        #expect(!PlaybackSettings.isInOverlap(time: 199.8, duration: 200, fade: 6))
        // A 9 s track gives at most 3 s.
 #expect(!PlaybackSettings.isInOverlap(time: 5, duration: 9, fade: 12))
        #expect(PlaybackSettings.isInOverlap(time: 6.5, duration: 9, fade: 12))
    }

    @MainActor @Test func speedAndOverlapPersist() {
 let defaults = UserDefaults(suiteName: "melo.test.\(UUID())")!
        let settings = PlaybackSettings(defaults: defaults)
        #expect(settings.speed == 1 && !settings.overlapsTracks)
        var changes = 0
        settings.onSpeedChange = { changes += 1 }
        settings.speed = 1.25
 settings.speed = 1.25
        settings.overlapsTracks = true
        #expect(changes == 1)
        let reloaded = PlaybackSettings(defaults: defaults)
        #expect(reloaded.speed == 1.25 && reloaded.overlapsTracks)
    }
}
