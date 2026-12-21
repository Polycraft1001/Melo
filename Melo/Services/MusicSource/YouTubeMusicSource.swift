import Foundation

/// `MusicSourceService` backed by YouTube Music (InnerTube for the catalogue,
/// YouTubeKit for audio streams).
final class YouTubeMusicSource: MusicSourceService {
    private let client: InnerTubeClient
    private let resolver: StreamResolver
    private let cache: StreamURLCache

    init(client: InnerTubeClient = InnerTubeClient(),
  resolver: StreamResolver = StreamResolver(),
  cache: StreamURLCache = StreamURLCache()) {
        self.client = client
        self.resolver = resolver
        self.cache = cache
    }

    func search(_ query: String, category: SearchCategory) async throws -> SearchResult {
 let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return .empty(query: query, category: category) }
 let data = try await client.search(query: query, category: category)
        return try InnerTubeParser.searchResult(from: data, query: query, category: category)
    }

    func loadMore(after previous: SearchResult) async throws -> SearchResult {
        guard let token = previous.continuation else {
     return .empty(query: previous.query, category: previous.category)
        }
        let data = try await client.searchContinuation(token: token)
        var page = try InnerTubeParser.searchResult(from: data, query: previous.query, category: previous.category)
 // Pages can overlap a little: never return an item already shown.
 let known = Set(previous.items.map(\.id))
        page.items.removeAll { known.contains($0.id) }
        // A page with nothing new ends the pagination instead of looping forever.
        if page.items.isEmpty { page.continuation = nil }
        return page
    }

    func suggestions(for query: String) async throws -> [String] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return try InnerTubeParser.suggestions(from: try await client.suggestions(input: query))
    }

    func album(id: String) async throws -> Album {
        try InnerTubeParser.album(from: try await client.browse(id: id), id: id)
    }

    func playlist(id: String) async throws -> Playlist {
        let browseID = id.hasPrefix("VL") ? id : "VL" + id
        return try InnerTubeParser.playlist(from: try await client.browse(id: browseID),
         id: InnerTubeParser.playlistID(fromBrowseID: browseID))
    }

    func stream(for trackID: String, forceRefresh: Bool) async throws -> StreamInfo {
        let resolver = resolver
        // A forced refresh means the fast URL was rejected (403): this time honor
        // YouTube's availability delay.
        return try await cache.stream(for: trackID, forceRefresh: forceRefresh) {
     try await resolver.resolve(trackID: trackID, honorAvailability: forceRefresh)
 }
    }

    func prefetch(_ trackIDs: [String]) async {
 let resolver = resolver
        await withTaskGroup(of: Void.self) { group in
     for id in trackIDs.prefix(2) {
  group.addTask { [cache] in
      _ = try? await cache.stream(for: id) { try await resolver.resolve(trackID: id) }
         }
     }
        }
    }

    func warmUp() async {
        await resolver.warmUp()
    }
}
