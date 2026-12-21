import Foundation
import Testing
@testable import Melo

struct PlaylistImportTests {

    // MARK: Link detection

    @Test(arguments: [
 ("https://open.spotify.com/playlist/37i9dQZF1DXcBWIGoYBM5M?si=abc", ImportSource.spotify(kind: "playlist", id: "37i9dQZF1DXcBWIGoYBM5M")),
 ("https://open.spotify.com/intl-fr/album/4m2880jivSbbyEGAKfITCa", .spotify(kind: "album", id: "4m2880jivSbbyEGAKfITCa")),
        ("spotify:playlist:37i9dQZF1DXcBWIGoYBM5M", .spotify(kind: "playlist", id: "37i9dQZF1DXcBWIGoYBM5M")),
        ("https://music.youtube.com/playlist?list=PL4fGSI1pDJn6puJdseH2Rt9sMvt9E2M4i", .youtubePlaylist(id: "PL4fGSI1pDJn6puJdseH2Rt9sMvt9E2M4i")),
        ("https://www.youtube.com/watch?v=abc&list=PLxyz", .youtubePlaylist(id: "PLxyz")),
 ("www.deezer.com/fr/playlist/908622995", .deezerPlaylist(id: "908622995")),
    ])
    func detectsLinks(input: String, expected: ImportSource) {
 #expect(ImportSource.detect(input) == expected)
    }

    @Test func textIsDetectedAsList() {
        #expect(ImportSource.detect("Daft Punk - One More Time\nJustice - D.A.N.C.E.") ==
  .text("Daft Punk - One More Time\nJustice - D.A.N.C.E."))
        #expect(ImportSource.detect("   ") == nil)
    }

    // MARK: Spotify

    @Test func parsesSpotifyEmbedFixture() throws {
 let url = try #require(Bundle(for: ImportFixtureToken.self).url(forResource: "spotify_embed_playlist", withExtension: "html"))
        let parsed = try PlaylistImportParser.spotifyEmbed(html: String(contentsOf: url, encoding: .utf8))
        #expect(parsed.name == "Today’s Top Hits")
 #expect(parsed.tracks.count == 3)
 #expect(parsed.tracks[0].title == "Stop The Wedding!")
        #expect(parsed.tracks[0].artist == "Ashe")
        #expect(parsed.tracks[0].duration == 198.84)
 #expect(!parsed.mayBeTruncated)
    }

    @Test func spotifyWithoutDataThrows() {
        #expect(throws: MusicSourceError.decoding) { try PlaylistImportParser.spotifyEmbed(html: "<html></html>") }
    }

    // MARK: Deezer

    @Test func parsesDeezerPage() throws {
        let data = Data(#"{"data":[{"title":"Hey Jude","duration":429,"artist":{"name":"The Beatles"}}],"total":50,"next":"https://api.deezer.com/playlist/1/tracks?index=1"}"#.utf8)
        let page = try PlaylistImportParser.deezerTracksPage(data)
        #expect(page.tracks == [ImportedTrack(title: "Hey Jude", artist: "The Beatles", duration: 429)])
 #expect(page.next?.query?.contains("index=1") == true)
    }

    @Test func deezerErrorIsNotFound() {
        let data = Data(#"{"error":{"type":"DataException","message":"no data","code":800}}"#.utf8)
        #expect(throws: MusicSourceError.notFound) { try PlaylistImportParser.deezerPlaylistName(data) }
    }

    // MARK: Text list

    @Test func parsesTextList() {
        let tracks = PlaylistImportParser.textList("""
        1. Daft Punk - One More Time
        • Stromae – Alors on danse

        Justice | D.A.N.C.E.
        Bohemian Rhapsody
        """)
        #expect(tracks.map(\.artist) == ["Daft Punk", "Stromae", "Justice", ""])
        #expect(tracks.map(\.title) == ["One More Time", "Alors on danse", "D.A.N.C.E.", "Bohemian Rhapsody"])
    }

    // MARK: Matching

    private func track(_ title: String, _ artist: String, _ duration: TimeInterval?) -> Track {
        Track(id: UUID().uuidString, title: title, artistName: artist, duration: duration)
    }

    @Test func normalizeRemovesNoise() {
        #expect(TrackMatcher.normalize("Hey Jude - Remastered 2015") == "hey jude")
        #expect(TrackMatcher.normalize("Désolé (feat. Gims)") == "desole")
    }

    @Test func picksTheRightCandidate() throws {
        let wanted = ImportedTrack(title: "Hey Jude (Remastered 2015)", artist: "The Beatles", duration: 429)
        let candidates = [
     track("Hey Jude (Cover)", "Random Band", 300),
     track("Hey Jude", "The Beatles", 431),
     track("Let It Be", "The Beatles", 243),
 ]
        let best = try #require(TrackMatcher.best(candidates, for: wanted))
        #expect(best.track.artistName == "The Beatles" && best.track.title == "Hey Jude")
 #expect(best.score >= 0.7)
    }

    @Test func unrelatedResultScoresLow() {
 let wanted = ImportedTrack(title: "One More Time", artist: "Daft Punk", duration: 320)
        #expect(TrackMatcher.score(track("Shape of You", "Ed Sheeran", 233), for: wanted) < 0.4)
    }
}

private final class ImportFixtureToken {}
