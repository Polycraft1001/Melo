import Foundation
import Testing
@testable import Melo

struct ClipTests {
    private func track(_ id: String, _ title: String, _ artist: String = "Daft Punk", duration: TimeInterval? = 320,
                       artwork: String? = nil) -> Track {
        Track(id: id, title: title, artistName: artist, duration: duration, artworkURL: artwork.flatMap(URL.init(string:)))
    }

    @Test func videosAreRecognisedByTheirArtwork() {
        #expect(ClipMatcher.isVideo(track("a", "T", artwork: "https://i.ytimg.com/vi/a/hq720.jpg")))
        #expect(!ClipMatcher.isVideo(track("a", "T", artwork: "https://lh3.googleusercontent.com/a=w544-h544")))
        #expect(!ClipMatcher.isVideo(track("a", "T")))
    }

    @Test func officialClipIsChosen() {
        let song = track("song", "One More Time")
        let videos = [
            track("live", "One More Time (Live)"),
            track("other", "Around the World"),
            track("clip", "Daft Punk - One More Time (Official Video)", duration: 322),
        ]
        #expect(ClipMatcher.best(videos, for: song)?.id == "clip")
    }

    @Test func otherVersionsAndLengthsAreRefused() {
        let song = track("song", "One More Time")
        #expect(ClipMatcher.best([track("a", "One More Time (Karaoke)")], for: song) == nil)
        #expect(ClipMatcher.best([track("a", "One More Time", duration: 480)], for: song) == nil)
        #expect(ClipMatcher.best([track("a", "One More Time", "Somebody Else", duration: 345)], for: song) == nil)
        // A live song accepts a live video.
        #expect(ClipMatcher.best([track("a", "One More Time (Live)")], for: track("s", "One More Time (Live)"))?.id == "a")
    }

    @Test func clipIsOnlyMovedWhenNeeded() {
        #expect(!ClipPlayer.needsSeek(drift: 0.3, sinceLastSeek: 60))
        #expect(ClipPlayer.needsSeek(drift: -0.8, sinceLastSeek: 60))
        #expect(!ClipPlayer.needsSeek(drift: 0.8, sinceLastSeek: 1))
        #expect(ClipPlayer.needsSeek(drift: 40, sinceLastSeek: 1))
    }

    @MainActor @Test func settingIsOffByDefaultAndPersists() {
        let defaults = UserDefaults(suiteName: "melo.test.\(UUID())")!
        let settings = PlaybackSettings(defaults: defaults)
        #expect(!settings.showsVideoClips)
        settings.showsVideoClips = true
        #expect(PlaybackSettings(defaults: defaults).showsVideoClips)
    }
}
