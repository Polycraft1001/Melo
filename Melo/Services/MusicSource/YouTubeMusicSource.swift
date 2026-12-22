import Foundation

/// `MusicSourceService` backed by YouTube Music (InnerTube for the catalogue,
/// HLS streams via InnerTube's VISIONOS client, YouTubeKit as a fallback).
final class YouTubeMusicSource: MusicSourceService {
    private let client: InnerTubeClient
    private let resolver: StreamResolver
    private let fastResolver: InnerTubeStreamResolver
    private let cache: StreamURLCache

    init(client: InnerTubeClient = InnerTubeClient(),
  resolver: StreamResolver = StreamResolver(),
  fastResolver: InnerTubeStreamResolver = InnerTubeStreamResolver(),
  cache: StreamURLCache = StreamURLCache()) {
        self.client = client
        self.resolver = resolver
 self.fastResolver = fastResolver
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

    func artist(id: String) async throws -> ArtistPage {
        try InnerTubeParser.artist(from: try await client.browse(id: id), id: id)
    }

    func releases(_ more: ArtistPage.More) async throws -> [SearchItem] {
        try InnerTubeParser.releases(from: try await client.browse(id: more.browseID, params: more.params))
    }

    func radio(for trackID: String) async throws -> [Track] {
        try InnerTubeParser.radio(from: try await client.next(videoID: trackID, playlistID: "RDAMVM" + trackID))
    }

    func playlist(id: String) async throws -> Playlist {
        let browseID = id.hasPrefix("VL") ? id : "VL" + id
        let first = try await client.browse(id: browseID)
        var playlist = try InnerTubeParser.playlist(from: first, id: InnerTubeParser.playlistID(fromBrowseID: browseID))
        // InnerTube gives 100 tracks per page: follow the continuations to get them all.
        var tracks = playlist.tracks ?? []
        var token = InnerTubeParser.playlistContinuation(from: first)
        var pages = 1
 while let current = token, pages < Self.maxPlaylistPages {
     let page = try await client.browseContinuation(token: current)
     let more = try InnerTubeParser.playlistContinuationTracks(from: page)
     guard !more.isEmpty else { break }
     tracks += more
     let next = InnerTubeParser.playlistContinuation(from: page)
     token = next == current ? nil : next
     pages += 1
        }
        playlist.tracks = tracks
 if (playlist.trackCount ?? 0) < tracks.count { playlist.trackCount = tracks.count }
 return playlist
    }

    /// Safety guard against a continuation loop (200 pages ≈ 20 000 tracks).
    static let maxPlaylistPages = 200

    func stream(for trackID: String, forceRefresh: Bool) async throws -> StreamInfo {
        let fast = fastResolver, slow = resolver
        return try await cache.stream(for: trackID, forceRefresh: forceRefresh) {
     try await Self.resolve(trackID, fast: fast, slow: slow, afterFailure: forceRefresh)
        }
    }

    /// HLS via InnerTube (~0.5 s) first; YouTubeKit (~8 s) only as a fallback.
    /// After a playback failure (`afterFailure`), YouTubeKit also honors YouTube's availability delay.
    private static func resolve(_ trackID: String, fast: InnerTubeStreamResolver, slow: StreamResolver,
    afterFailure: Bool) async throws -> StreamInfo {
        do {
     return try await fast.resolve(trackID: trackID)
        } catch let error as MusicSourceError {
            switch error {
            case .noConnection, .timeout: throw error
     case .streamUnavailable(.ageRestricted), .streamUnavailable(.privateVideo),
   .streamUnavailable(.unavailable), .streamUnavailable(.liveStream): throw error
     default: break
     }
        } catch {}
        return try await slow.resolve(trackID: trackID, honorAvailability: afterFailure)
    }

    func prefetch(_ trackIDs: [String]) async {
        let fast = fastResolver, slow = resolver
 await withTaskGroup(of: Void.self) { group in
     for id in trackIDs.prefix(5) {
  group.addTask { [cache] in
      _ = try? await cache.stream(for: id) {
   try await Self.resolve(id, fast: fast, slow: slow, afterFailure: false)
      }
  }
     }
 }
    }

    /// Fetches the anonymous visitor data so the first track only costs one request.
    func warmUp() async {
 _ = try? await VisitorDataProvider.shared.value()
    }
}
