import Foundation

/// Keeps resolved stream URLs until they expire.
///
/// - Concurrent requests for the same track share a single resolution
///   (e.g. "play" tapped twice, or prefetching the next track while it starts).
/// - Expired entries are never returned (see `StreamInfo.isExpired`).
actor StreamURLCache {
    typealias Resolver = @Sendable () async throws -> StreamInfo

    private var entries: [String: StreamInfo] = [:]
    private var inFlight: [String: Task<StreamInfo, any Error>] = [:]
    private let maxEntries: Int
    private let now: @Sendable () -> Date

    init(maxEntries: Int = 200, now: @escaping @Sendable () -> Date = { Date() }) {
        self.maxEntries = maxEntries
        self.now = now
    }

    /// Valid cached stream for `trackID`, if any.
    func cached(_ trackID: String) -> StreamInfo? {
 guard let entry = entries[trackID] else { return nil }
 guard !entry.isExpired(at: now()) else {
            entries[trackID] = nil
     return nil
        }
        return entry
    }

    /// Returns a valid stream, calling `resolve` only when needed.
    func stream(for trackID: String, forceRefresh: Bool = false, resolve: @escaping Resolver) async throws -> StreamInfo {
        if forceRefresh {
            entries[trackID] = nil
        } else if let cached = cached(trackID) {
     return cached
        }

        if let running = inFlight[trackID] {
     return try await running.value
 }

 let task = Task { try await resolve() }
 inFlight[trackID] = task
        defer { inFlight[trackID] = nil }

        let info = try await task.value
 insert(info)
        return info
    }

    func invalidate(_ trackID: String) {
        entries[trackID] = nil
    }

    func removeAll() {
        entries.removeAll()
    }

    var count: Int { entries.count }

    private func insert(_ info: StreamInfo) {
        if entries.count >= maxEntries {
     let date = now()
     entries = entries.filter { !$0.value.isExpired(at: date) }
        }
        if entries.count >= maxEntries,
    let oldest = entries.min(by: { $0.value.expiresAt < $1.value.expiresAt })?.key {
     entries[oldest] = nil
 }
        entries[info.trackID] = info
    }
}
