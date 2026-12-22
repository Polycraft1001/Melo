import Foundation
import SwiftData
import Testing
@testable import Melo

/// Lyrics (LRC parsing, LRCLIB record choice), radio (parser, queue) and listening recap.
struct LyricsTests {
    @Test func parsesLRCWithSeveralTimestampsAndMetadata() {
        let lrc = "[ar:Daft Punk]\n[00:17.12] One more time\n[00:20.50][01:10.00] We're gonna celebrate\n[00:25.3]\n"
        let lines = Lyrics.parseLRC(lrc)
        #expect(lines.map(\.time) == [17.12, 20.5, 25.3, 70])
        #expect(lines[1].text == "We're gonna celebrate")
        #expect(lines[2].text.isEmpty)
    }

    @Test func currentLineFollowsTime() {
        let lyrics = Lyrics(synced: Lyrics.parseLRC("[00:10.00]a\n[00:20.00]b\n[00:30.00]c"))
        #expect(lyrics.currentIndex(at: 5) == nil)
 #expect(lyrics.currentIndex(at: 10) == 0)
        #expect(lyrics.currentIndex(at: 29.9) == 1)
 #expect(lyrics.currentIndex(at: 400) == 2)
    }

    @Test func titleNoiseIsRemovedForTheLookup() {
 #expect(LyricsService.cleanTitle("Missing (Todd Terry Remix) [Official Music Video]") == "Missing (Todd Terry Remix)")
 #expect(LyricsService.cleanTitle("Tout va bien (Clip officiel)") == "Tout va bien")
        #expect(LyricsService.mainArtist("Orelsan feat. Stromae") == "Orelsan")
    }

    @Test func bestRecordPrefersMatchingAndSynced() throws {
 let track = Track(id: "x", title: "One More Time", artistName: "Daft Punk", duration: 320)
        let json = #"""
        [{"id":1,"trackName":"One More Time","artistName":"Daft Punk","duration":320,"plainLyrics":"One more time"},
         {"id":2,"trackName":"One More Time","artistName":"Daft Punk","duration":321,"plainLyrics":"x","syncedLyrics":"[00:01.00]One more time"},
         {"id":3,"trackName":"Other Song","artistName":"Someone","duration":100,"syncedLyrics":"[00:01.00]x"}]
        """#
 let records = try JSONDecoder().decode([LyricsService.Record].self, from: Data(json.utf8))
        #expect(LyricsService.best(records, for: track)?.id == 2)
        #expect(LyricsService.best([records[2]], for: track) == nil)
    }
}

struct RadioTests {
    private func fixture(_ name: String) throws -> Data {
 let url = try #require(Bundle(for: FixtureToken.self).url(forResource: name, withExtension: "json"))
 return try Data(contentsOf: url)
    }

    /// `next_radio.json`: reduced real `next` answer (RDAMVM radio), captured 2026-12-22.
    @Test func parsesRadioFixture() throws {
 let tracks = try InnerTubeParser.radio(from: fixture("next_radio"))
        #expect(tracks.count == 4)
        let second = try #require(tracks.dropFirst().first)
 #expect(second.id == "IAkY5m00rpY")
        #expect(second.title.hasPrefix("Missing"))
        #expect(second.artistName == "Everything But The Girl et Todd Terry")
 #expect(second.artistID == "UCJy3YofcwT_vPyo-EIlHsZg")
        #expect(second.duration == 247)
        #expect(Set(tracks.map(\.id)).count == tracks.count)
    }

    @Test func clockDuration() {
        #expect(InnerTubeParser.clockDuration("4:07") == 247)
        #expect(InnerTubeParser.clockDuration("1:02:03") == 3723)
        #expect(InnerTubeParser.clockDuration("live") == nil)
    }

    @Test func replaceUpcomingKeepsHistoryAndCurrent() {
        var queue = PlaybackQueue()
        let t = PreviewData.tracks
 queue.replace(with: Array(t.prefix(3)), startAt: 1)
 queue.replaceUpcoming(with: [t[3]])
 #expect(queue.items.map(\.track.id) == [t[0].id, t[1].id, t[3].id])
        #expect(queue.current?.id == t[1].id)
 #expect(!queue.isShuffled)
    }

    @MainActor @Test func serviceStartsRadio() async {
        let environment = AppEnvironment.preview()
 let seed = PreviewData.tracks[2]
 environment.player.startRadio(from: seed)
        await environment.player.waitForRadio()
        #expect(environment.player.currentTrack?.id == seed.id)
        #expect(environment.player.queue.upcoming.count == PreviewData.tracks.count - 1)
        #expect(!environment.player.queue.upcoming.contains { $0.track.id == seed.id })
 environment.player.stop()
    }
}

struct ListeningRecapTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }

    private func play(_ id: String, _ artist: String, day: Int, hour: Int, duration: TimeInterval = 200) -> ListeningRecap.Play {
 let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
        return .init(track: Track(id: id, title: "T\(id)", artistName: artist, duration: duration), playedAt: date)
    }

    @Test func computesTopsTimeHoursAndStreak() {
        let plays = [
     play("a", "Stromae", day: 20, hour: 21), play("a", "Stromae", day: 21, hour: 21),
     play("b", "Stromae, Orelsan", day: 22, hour: 21), play("c", "Angèle", day: 22, hour: 8),
     play("old", "Zaz", day: 1, hour: 10),
 ]
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 23))!
        let week = ListeningRecap.make(plays, period: .week, now: now, calendar: calendar)
        #expect(week.playCount == 4)
 #expect(week.listeningTime == 800)
        #expect(week.topTracks.first?.item.id == "a" && week.topTracks.first?.count == 2)
        #expect(week.topArtists.first == .init(item: "Stromae", count: 3))
        #expect(week.distinctArtists == 2)
 #expect(week.busiestHour == 21)
 #expect(week.longestStreak == 3)

        let all = ListeningRecap.make(plays, period: .all, now: now, calendar: calendar)
 #expect(all.playCount == 5 && all.distinctArtists == 3)
    }

    @Test func emptyHistory() {
        let recap = ListeningRecap.make([], period: .all)
        #expect(recap.playCount == 0 && recap.busiestHour == nil && recap.longestStreak == 0)
    }

    @MainActor @Test func repositoryReturnsPlaysSinceADate() throws {
        let library = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
        let t = PreviewData.tracks
        let start = Date(timeIntervalSince1970: 1_000_000)
        library.recordPlay(t[0], at: start)
        library.recordPlay(t[1], at: start.addingTimeInterval(3600))
        #expect(library.plays(since: start.addingTimeInterval(60)).map(\.track.id) == [t[1].id])
        #expect(library.plays(since: nil).count == 2)
    }
}
