import Foundation
import Testing
@testable import Melo

/// Thread-safe mutable clock and call counter for the cache tests.
private final class TestState: @unchecked Sendable {
    private let lock = NSLock()
    private var _now = Date(timeIntervalSince1970: 1_000_000)
    private var _calls = 0

    var now: Date { lock.withLock { _now } }
    var calls: Int { lock.withLock { _calls } }
    func advance(_ seconds: TimeInterval) { lock.withLock { _now += seconds } }
    func recordCall() { lock.withLock { _calls += 1 } }
}

struct StreamURLCacheTests {

    private func info(_ id: String, expiresIn seconds: TimeInterval, from state: TestState) -> StreamInfo {
        StreamInfo(trackID: id, url: URL(string: "https://example.com/\(id)")!,
     expiresAt: state.now.addingTimeInterval(seconds))
    }

    @Test func reusesValidEntry() async throws {
 let state = TestState()
        let cache = StreamURLCache(now: { state.now })
        let resolve: StreamURLCache.Resolver = { state.recordCall(); return self.info("a", expiresIn: 3600, from: state) }

 _ = try await cache.stream(for: "a", resolve: resolve)
 _ = try await cache.stream(for: "a", resolve: resolve)
        #expect(state.calls == 1)
    }

    @Test func refreshesExpiredEntry() async throws {
        let state = TestState()
        let cache = StreamURLCache(now: { state.now })
        let resolve: StreamURLCache.Resolver = { state.recordCall(); return self.info("a", expiresIn: 3600, from: state) }

        _ = try await cache.stream(for: "a", resolve: resolve)
 state.advance(3600 - StreamInfo.expirationMargin + 1) // inside the safety margin
 #expect(await cache.cached("a") == nil)
        _ = try await cache.stream(for: "a", resolve: resolve)
        #expect(state.calls == 2)
    }

    @Test func forceRefreshBypassesCache() async throws {
        let state = TestState()
        let cache = StreamURLCache(now: { state.now })
        let resolve: StreamURLCache.Resolver = { state.recordCall(); return self.info("a", expiresIn: 3600, from: state) }

        _ = try await cache.stream(for: "a", resolve: resolve)
 _ = try await cache.stream(for: "a", forceRefresh: true, resolve: resolve)
        #expect(state.calls == 2)
    }

    @Test func concurrentRequestsShareOneResolution() async throws {
 let state = TestState()
        let cache = StreamURLCache(now: { state.now })
        let resolve: StreamURLCache.Resolver = {
     state.recordCall()
     try await Task.sleep(for: .milliseconds(100))
     return self.info("a", expiresIn: 3600, from: state)
 }

        async let first = cache.stream(for: "a", resolve: resolve)
 async let second = cache.stream(for: "a", resolve: resolve)
 _ = try await (first, second)
        #expect(state.calls == 1)
    }

    @Test func failuresAreNotCached() async throws {
        let state = TestState()
        let cache = StreamURLCache(now: { state.now })

        await #expect(throws: MusicSourceError.streamUnavailable(.extractionFailed)) {
     try await cache.stream(for: "a") { throw MusicSourceError.streamUnavailable(.extractionFailed) }
 }
 let info = try await cache.stream(for: "a") { self.info("a", expiresIn: 3600, from: state) }
        #expect(info.trackID == "a")
    }

    @Test func evictsWhenFull() async throws {
        let state = TestState()
        let cache = StreamURLCache(maxEntries: 2, now: { state.now })
        for (index, id) in ["a", "b", "c"].enumerated() {
     _ = try await cache.stream(for: id) { self.info(id, expiresIn: 3600 + Double(index), from: state) }
 }
 #expect(await cache.count == 2)
        #expect(await cache.cached("a") == nil) // earliest expiration evicted first
 #expect(await cache.cached("c") != nil)
    }
}

struct MusicSourceErrorTests {
    @Test func mapsURLErrors() {
 #expect(MusicSourceError.from(URLError(.notConnectedToInternet)) == .noConnection)
 #expect(MusicSourceError.from(URLError(.timedOut)) == .timeout)
    }

    @Test func everyErrorHasAMessage() {
        let errors: [MusicSourceError] = [.noConnection, .timeout, .rateLimited, .httpStatus(500), .decoding,
     .notFound, .streamUnavailable(.regionBlocked), .unknown("x")]
 #expect(errors.allSatisfy { !($0.errorDescription ?? "").isEmpty })
    }

    @Test func mockSourceSearchAndStream() async throws {
 let source = MockMusicSource()
        let result = try await source.search("nuit", category: .all)
 #expect(result.tracks.map(\.id) == ["preview-1"])
 let stream = try await source.stream(for: "preview-1")
 #expect(stream.trackID == "preview-1")
        await #expect(throws: MusicSourceError.notFound) { try await source.stream(for: "unknown") }
    }
}
