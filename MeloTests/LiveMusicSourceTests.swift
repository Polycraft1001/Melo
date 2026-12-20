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
}
