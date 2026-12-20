import Foundation
import Testing
@testable import Melo

/// Parser tests against real InnerTube responses captured on 2026-12-20 ("daft punk", fr/FR).
/// If YouTube changes its format, re-capture the fixtures and fix the parser until these pass.
struct InnerTubeParserTests {

    private func fixture(_ name: String) throws -> Data {
        let url = try #require(Bundle(for: FixtureToken.self).url(forResource: name, withExtension: "json"),
          "Missing fixture \(name).json")
 return try Data(contentsOf: url)
    }

    @Test func songsSearch() throws {
 let result = try InnerTubeParser.searchResult(from: fixture("search_songs"), query: "daft punk", category: .songs)
        let tracks = result.tracks
        #expect(tracks.count >= 15)
        #expect(tracks.count == result.items.count, "the songs tab must only contain tracks")
 #expect(result.hasMore)

        let first = try #require(tracks.first)
        #expect(first.id == "khnokW3Mw24")
 #expect(first.title.hasPrefix("Instant Crush"))
 // Featured artists are kept: "Daft Punk et Julian Casablancas".
 #expect(first.artistName == "Daft Punk et Julian Casablancas")
 #expect(first.duration == 338)
        #expect(first.albumTitle != nil)
        #expect(first.artworkURL?.absoluteString.contains("w544-h544") == true)
        #expect(tracks.allSatisfy { !$0.artistName.isEmpty && $0.duration != nil })
    }

    @Test func allTabMixesKindsAndSkipsPodcasts() throws {
        let result = try InnerTubeParser.searchResult(from: fixture("search_all"), query: "daft punk", category: .all)
        let first = try #require(result.items.first)
 guard case .artist(let artist) = first else {
     Issue.record("Top result should be the artist card, got \(first)")
     return
        }
        #expect(artist.name == "Daft Punk")

 var kinds = Set<String>()
 for item in result.items {
     switch item {
     case .track: kinds.insert("track")
     case .artist: kinds.insert("artist")
     case .album: kinds.insert("album")
     case .playlist: kinds.insert("playlist")
     }
 }
        #expect(kinds == ["track", "artist", "album", "playlist"])

 // "Titre • 5:38" must not produce an artist called "Titre".
 #expect(result.tracks.allSatisfy { $0.artistName.lowercased() != "titre" })
        #expect(Set(result.items.map(\.id)).count == result.items.count)
    }

    @Test func videosSearch() throws {
        let result = try InnerTubeParser.searchResult(from: fixture("search_videos"), query: "daft punk", category: .videos)
 let first = try #require(result.tracks.first)
 #expect(first.artistName == "Daft Punk")
        #expect(first.duration == 335)
    }

    @Test func albumsSearch() throws {
 let result = try InnerTubeParser.searchResult(from: fixture("search_albums"), query: "daft punk", category: .albums)
        guard case .album(let album) = try #require(result.items.first) else {
     Issue.record("Expected an album"); return
        }
        #expect(album.id.hasPrefix("MPREb_"))
        #expect(album.title == "Random Access Memories")
        #expect(album.artistName == "Daft Punk")
 #expect(album.year == "2013")
    }

    @Test func artistsSearch() throws {
        let result = try InnerTubeParser.searchResult(from: fixture("search_artists"), query: "daft punk", category: .artists)
 #expect(!result.items.isEmpty)
        #expect(result.items.allSatisfy { if case .artist = $0 { true } else { false } })
    }

    @Test func playlistsSearchStripsVLPrefix() throws {
        let result = try InnerTubeParser.searchResult(from: fixture("search_playlists"), query: "daft punk", category: .playlists)
        guard case .playlist(let playlist) = try #require(result.items.first) else {
     Issue.record("Expected a playlist"); return
 }
        #expect(playlist.id == "PLRTT1eLEoNHc")
        #expect(playlist.title == "Daft Punk")
    }

    @Test func continuationPage() throws {
        let result = try InnerTubeParser.searchResult(from: fixture("search_continuation"), query: "daft punk", category: .songs)
        #expect(!result.tracks.isEmpty)
    }

    @Test func suggestions() throws {
 let suggestions = try InnerTubeParser.suggestions(from: fixture("suggestions"))
        #expect(suggestions.first == "daft punk")
 #expect(Set(suggestions).count == suggestions.count)
    }

    @Test func albumPage() throws {
        let album = try InnerTubeParser.album(from: fixture("album"), id: "MPREb_7ltM34kr0mH")
        #expect(album.title == "Discovery")
        #expect(album.artistName == "Daft Punk")
 #expect(album.year == "2001")
        let tracks = try #require(album.tracks)
        #expect(tracks.count == 14)
 #expect(tracks[0].title == "One More Time")
 #expect(tracks[0].duration == 321)
        #expect(tracks.allSatisfy { $0.artistName == "Daft Punk" && $0.albumTitle == "Discovery" && $0.artworkURL != nil })
    }

    @Test func playlistPage() throws {
 let playlist = try InnerTubeParser.playlist(from: fixture("playlist"), id: "PLdXJrX9OsbOVq2TKvUc3xGUp2Rm8nTUVh")
        #expect(playlist.title == "Best Of Daft Punk")
 #expect(playlist.trackCount == 24)
        let tracks = try #require(playlist.tracks)
        #expect(tracks.count >= 20)
 #expect(tracks[0].duration == 330)
 #expect(tracks[0].artistName == "aftkt")
    }

    @Test func invalidJSONThrowsDecoding() {
        #expect(throws: MusicSourceError.decoding) {
     try InnerTubeParser.searchResult(from: Data("not json".utf8), query: "x", category: .all)
 }
 #expect(throws: MusicSourceError.decoding) {
     try InnerTubeParser.searchResult(from: Data("{}".utf8), query: "x", category: .all)
        }
    }

    @Test(arguments: [("5:38", 338.0), ("1:02:05", 3725.0), ("0:07", 7.0)])
    func durationParsing(text: String, expected: Double) {
 #expect(InnerTubeParser.parseDuration(text) == expected)
    }

    @Test(arguments: ["2013", "Daft Punk", "5:3a", "12"])
    func nonDurationsAreRejected(text: String) {
 #expect(InnerTubeParser.parseDuration(text) == nil)
    }
}

/// Used to locate the test bundle.
private final class FixtureToken {}
