import Foundation
import Testing
@testable import Melo

/// Live radio stations (`RadioTests` in Lot3Tests covers the track-based radio).
struct LiveRadioTests {
    private let answer = #"""
    [{"stationuuid":"a1","name":" Radio Test ","url":"http://exemple.fr/live","url_resolved":"https://exemple.fr/live.mp3",
    "favicon":"","countrycode":"FR","tags":"pop,rock","codec":"MP3","bitrate":128,"hls":0},
    {"stationuuid":"a2","name":"Sans https","url":"http://exemple.fr/2","url_resolved":"http://exemple.fr/2","codec":"MP3","hls":0},
    {"stationuuid":"a3","name":"Ogg","url_resolved":"https://exemple.fr/3","codec":"OGG","hls":0},
    {"stationuuid":"a4","name":"HLS","url_resolved":"https://exemple.fr/4.m3u8","codec":"UNKNOWN","bitrate":0,"hls":1}]
    """#

    @Test func onlyPlayableStationsAreKept() throws {
        let stations = try RadioDirectory.decode(Data(answer.utf8)).compactMap(\.station)
        #expect(stations.map(\.id) == ["a1", "a4"])
        #expect(stations[0].name == "Radio Test" && stations[0].tags == ["pop", "rock"])
        #expect(stations[0].artworkURL == nil)
        #expect(throws: MusicSourceError.decoding) { try RadioDirectory.decode(Data("<html>".utf8)) }
    }

    @Test func searchOnlySendsTheChosenFilters() {
        let all = RadioDirectory.searchItems(query: "", countryCode: "", tag: nil, offset: 0).map(\.name)
        #expect(!all.contains("name") && !all.contains("countrycode") && !all.contains("tag"))
        let some = RadioDirectory.searchItems(query: "nova", countryCode: "FR", tag: "pop", offset: 60)
        #expect(some.contains(URLQueryItem(name: "countrycode", value: "FR")))
        #expect(some.contains(URLQueryItem(name: "offset", value: "60")))
    }

    @Test func stationsAreNotOrdinaryTracks() throws {
        let station = try #require(try RadioDirectory.decode(Data(answer.utf8)).first?.station)
        let track = station.track
        #expect(track.isLive && !track.isLocal && !track.isOnServer)
        #expect(!track.isDownloadable && track.shareURL == nil && track.duration == nil)
        #expect(!PreviewData.track.isLive)
    }

    @Test func routerPlaysKnownStations() async throws {
        let registry = RadioRegistry()
        let url = URL(string: "https://exemple.fr/live.mp3")!
        registry.remember([RadioStation(id: "a1", name: "Radio", streamURL: url)])
        let source = RadioAwareMusicSource(base: MockMusicSource(), registry: registry)
        #expect(try await source.stream(for: "radio.a1", forceRefresh: false).url == url)
        #expect(try await source.stream(for: PreviewData.track.id, forceRefresh: false).url.host() == "example.com")
        await #expect(throws: MusicSourceError.notFound) { try await source.radio(for: "radio.a1") }
    }

    @MainActor @Test func favoritesAreKept() {
        let name = "melo.test.\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let station = RadioStation(id: "a1", name: "Radio", streamURL: URL(string: "https://exemple.fr/live")!)
        let store = RadioStore(defaults: defaults)
        store.toggle(station)
        #expect(RadioStore(defaults: defaults).favorites == [station])
        store.toggle(station.track)
        #expect(RadioStore(defaults: defaults).favorites.isEmpty)
    }

    @Test func themesSuggestTheirGenres() {
        #expect(RadioGenre.all(for: .hardtekk).first?.tag == "hardstyle")
        #expect(RadioGenre.all(for: .whitegirl).first?.tag == "00s")
        for skin in AppSkin.allCases {
            let tags = RadioGenre.all(for: skin).map(\.tag)
            #expect(Set(tags).count == tags.count)
        }
    }

    @MainActor @Test func liveStationsCannotBeSeeked() {
        let player = PlayerService(source: MockMusicSource(latency: .seconds(60)))
        defer { player.stop() }
        player.play([Track(id: "radio.a1", title: "Radio", artistName: "")])
        #expect(player.isLive)
        player.seek(to: 30)
        #expect(player.currentTime == 0)
        player.previous()
        #expect(player.currentTrack?.id == "radio.a1")
    }
}
