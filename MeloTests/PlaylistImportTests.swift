import Foundation
import SwiftData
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

    @Test func detectsAppleMusicAndSoundCloud() {
        let apple = "https://music.apple.com/fr/playlist/todays-hits/pl.f4d106fed2bd41149aaacabb233eb5eb"
 #expect(ImportSource.detect(apple) == .appleMusic(URL(string: apple)!))
        let sc = "https://soundcloud.com/user-123/sets/ma-playlist"
        #expect(ImportSource.detect(sc) == .soundCloud(URL(string: sc)!))
    }

    // MARK: Apple Music, SoundCloud, CSV

    @Test func parsesAppleMusicPage() throws {
 let html = #"<html><script type="application/json" id="serialized-server-data">{"data":[{"data":{"sections":[{"itemKind":"containerDetailHeaderLockup","items":[{"title":"Ma playlist"}]},{"itemKind":"trackLockup","items":[{"title":"One More Time","artistName":"Daft Punk","duration":320000},{"title":""}]}]}}]}</script></html>"#
        let parsed = try PlaylistImportParser.appleMusicPage(html: html)
        #expect(parsed.name == "Ma playlist")
        #expect(parsed.tracks == [ImportedTrack(title: "One More Time", artist: "Daft Punk", duration: 320)])
        #expect(throws: (any Error).self) { try PlaylistImportParser.appleMusicPage(html: "<html></html>") }
    }

    @Test func parsesSoundCloudSet() throws {
        let json = #"{"kind":"playlist","title":"Set","tracks":[{"id":1,"title":"Intro","duration":60000,"user":{"username":"dj"},"publisher_metadata":{"artist":"","isrc":"FRZ001"}},{"id":2}]}"#
        let (name, entries) = try PlaylistImportParser.soundCloudPlaylist(Data(json.utf8))
        #expect(name == "Set")
        #expect(entries.count == 2)
 guard case .track(let first) = entries[0] else { Issue.record("première entrée incomplète"); return }
 #expect(first.artist == "dj" && first.duration == 60 && first.isrc == "FRZ001")
        #expect(entries[1] == .id(2))
 #expect(PlaylistImportParser.soundCloudClientID(script: #"x={client_id:"abcdefghijklmnopqrstuvwxyz012345"}"#) == "abcdefghijklmnopqrstuvwxyz012345")
    }

    @Test func parsesExportifyCSV() {
        let csv = "Track Name,Artist Name(s),Duration (ms),ISRC\n\"Harder, Better\",Daft Punk;Justice,224000,GBDUW0000059\nOne More Time,Daft Punk,320000,\n"
        let tracks = PlaylistImportParser.textList(csv)
        #expect(tracks.count == 2)
        #expect(tracks.first?.title == "Harder, Better")
 #expect(tracks.first?.artist == "Daft Punk, Justice")
        #expect(tracks.first?.duration == 224)
        #expect(tracks.first?.isrc == "GBDUW0000059")
        #expect(tracks.last?.isrc == nil)
        // A plain list is not mistaken for a CSV.
 #expect(PlaylistImportParser.csvList("Daft Punk - One More Time\nJustice - D.A.N.C.E.") == nil)
    }

    @Test func textIsDetectedAsList() {
        #expect(ImportSource.detect("Daft Punk - One More Time\nJustice - D.A.N.C.E.") ==
  .text("Daft Punk - One More Time\nJustice - D.A.N.C.E."))
        #expect(ImportSource.detect("   ") == nil)
    }

    // MARK: Spotify

    @Test func parsesSpotifyPathfinderPage() throws {
        let json = #"{"data":{"playlistV2":{"name":"Mix","content":{"totalCount":250,"items":[{"itemV2":{"data":{"name":"One More Time","artists":{"items":[{"profile":{"name":"Daft Punk"}}]},"trackDuration":{"totalMilliseconds":320000}}}},{"itemV2":{"data":{}}}]}}}}"#
 let page = try PlaylistImportParser.spotifyPathfinderPage(Data(json.utf8))
 #expect(page.name == "Mix")
        #expect(page.totalCount == 250)
        #expect(page.itemCount == 2)
        #expect(page.tracks == [ImportedTrack(title: "One More Time", artist: "Daft Punk", duration: 320)])
    }

    @Test func extractsSpotifyHashAndBundle() {
        let hash = String(repeating: "a1", count: 32)
        #expect(PlaylistImportParser.spotifyFetchPlaylistHash(bundle: #"x=new A("fetchPlaylist","query","\#(hash)",null)"#) == hash)
        #expect(PlaylistImportParser.spotifyWebPlayerBundle(html: #"<script src="https://open.spotifycdn.com/cdn/build/web-player/web-player.b88ee5a7.js">"#)?
     .lastPathComponent == "web-player.b88ee5a7.js")
    }

    @Test func readsYouTubeContinuationToken() {
        let json = #"{"onResponseReceivedActions":[{"appendContinuationItemsAction":{"continuationItems":[{"continuationItemRenderer":{"continuationEndpoint":{"continuationCommand":{"token":"NEXT"}}}}]}}]}"#
 #expect(InnerTubeParser.playlistContinuation(from: Data(json.utf8)) == "NEXT")
 #expect(InnerTubeParser.playlistContinuation(from: Data("{}".utf8)) == nil)
    }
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

    // MARK: Manual replacement

    @Test func candidatesAreRankedByScore() async throws {
        let source = MockMusicSource(tracks: [
     track("Hey Jude (Cover)", "Random Band", 300),
     track("Let It Be", "The Beatles", 243),
     track("Hey Jude", "The Beatles", 431),
 ])
        let importer = PlaylistImporter(source: source)
        let wanted = ImportedTrack(title: "Hey Jude", artist: "The Beatles", duration: 430)
        // The mock matches the query as a substring: "Hey" keeps both versions of Hey Jude.
        let ranked = try await importer.candidates(for: wanted, query: "Hey")
        #expect(ranked.map(\.artistName) == ["The Beatles", "Random Band"])
    }

    @MainActor @Test func replaceSelectsTheChosenTrack() async throws {
        let chosen = track("Hey Jude", "The Beatles", 431)
        let library = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
 let viewModel = ImportViewModel(source: MockMusicSource(tracks: [chosen]), library: library)
        viewModel.input = "Nobody - Unknown Song"
        viewModel.start()
 for _ in 0..<200 where viewModel.phase != .preview { try await Task.sleep(for: .milliseconds(10)) }
        let row = try #require(viewModel.matches.first)
        #expect(row.confidence == .none && !row.isSelected)

        let options = try await viewModel.candidates(for: row.id, query: "Jude")
        viewModel.replace(row.id, with: try #require(options.first))
        #expect(viewModel.matches.first?.confidence == .good)
        #expect(viewModel.selectedTracks.map(\.id) == [chosen.id])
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
