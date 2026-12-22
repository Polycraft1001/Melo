import Foundation
import Testing
@testable import Melo

/// Live checks against the real YouTube services. Skipped by default (network, slow, flaky).
/// Run them with: `MELO_LIVE_TESTS=1 xcodebuild test …` or by setting the variable in the scheme.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["MELO_LIVE_TESTS"] == "1"))
struct LiveMusicSourceTests {
    let source = YouTubeMusicSource()

    @Test func searchThenResolveStream() async throws {
 let result = try await source.search("daft punk one more time", category: .songs)
        let track = try #require(result.tracks.first)

 let stream = try await source.stream(for: track.id)
        #expect(stream.url.host()?.contains("googlevideo.com") == true)
 #expect(stream.expiresAt > .now)

        // The URL must really serve audio (first bytes only, nothing is downloaded).
 var request = URLRequest(url: stream.url)
        request.setValue("bytes=0-1023", forHTTPHeaderField: "Range")
 let (_, response) = try await URLSession.shared.data(for: request)
 let status = (response as? HTTPURLResponse)?.statusCode
        #expect(status == 206 || status == 200)
    }

    @Test func paginationReturnsNewItems() async throws {
 let first = try await source.search("daft punk", category: .songs)
 let second = try await source.loadMore(after: first)
 #expect(!second.items.isEmpty)
        #expect(Set(first.items.map(\.id)).isDisjoint(with: second.items.map(\.id)))
    }

    /// End-to-end: search, then let PlayerService really start the audio.
    @MainActor
    @Test func playerReallyStartsPlaying() async throws {
 let result = try await source.search("daft punk one more time", category: .songs)
 let track = try #require(result.tracks.first)
 let player = PlayerService(source: source)
 player.play(track)

 var reached = false
 for _ in 0..<120 { // up to 60 s
     try await Task.sleep(for: .milliseconds(500))
     if case .failed(let message) = player.status { Issue.record("Playback failed: \(message)"); break }
     if player.status == .playing && player.currentTime > 1 { reached = true; break }
 }
 #expect(reached, "status: \(player.status), time: \(player.currentTime)")
 player.stop()
    }
}

/// Real imports (network). Opt-in like the other live tests.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["MELO_LIVE_TESTS"] == "1"))
struct LiveImportTests {
    let importer = PlaylistImporter(source: YouTubeMusicSource())

    @Test(.timeLimit(.minutes(1)))
    func spotifyAlbumIsReadAndMatched() async throws {
        let parsed = try await importer.read(.spotify(kind: "album", id: "4m2880jivSbbyEGAKfITCa"))
        #expect(parsed.name == "Random Access Memories")
        #expect(parsed.tracks.count == 13)
 var good = 0
        for wanted in parsed.tracks.prefix(4) {
     let match = await importer.match(wanted)
     if match.confidence == .good { good += 1 }
     print("[IMPORT] \(wanted.artist) – \(wanted.title) → \(match.track?.artistName ?? "∅") – \(match.track?.title ?? "∅") (\(String(format: "%.2f", match.score)))")
        }
        #expect(good >= 3)
    }

    @Test(.timeLimit(.minutes(1)))
    func deezerPlaylistIsRead() async throws {
        let parsed = try await importer.read(.deezerPlaylist(id: "908622995"))
        #expect(parsed.tracks.count >= 20)
 print("[IMPORT] Deezer « \(parsed.name) » : \(parsed.tracks.count) titres")
    }

    @Test(.timeLimit(.minutes(1)))
    func spotifyPlaylistOver100IsFullyRead() async throws {
 let parsed = try await importer.read(.spotify(kind: "playlist", id: "37i9dQZF1DX4o1oenSJRJd"))
        print("[IMPORT] Spotify « \(parsed.name) » : \(parsed.tracks.count) titres")
        #expect(parsed.tracks.count > 100)
        #expect(!parsed.mayBeTruncated)
    }

    @Test(.timeLimit(.minutes(1)))
    func youtubePlaylistOver100IsFullyRead() async throws {
        let tracks = try await importer.youtubeTracks(id: "PLw-VjHDlEOgs658kAHR_LAaILBXb-s6Q5")
        print("[IMPORT] YouTube : \(tracks.count) titres")
        #expect(tracks.count > 100)
    }
}
