import Foundation

/// Everything the app needs from a music catalogue.
///
/// The rest of the app only knows this protocol: the YouTube implementation relies on
/// unofficial endpoints that can break at any time, so it must stay replaceable
/// (another library, a backend of ours, a mock for previews and tests…).
protocol MusicSourceService: Sendable {
    /// First page of results for `query`, filtered by `category`.
    func search(_ query: String, category: SearchCategory) async throws -> SearchResult

    /// Next page after `previous`. Returns **only the new items**, with the next
    /// continuation token. Callers should not call it when `previous.hasMore` is false.
    func loadMore(after previous: SearchResult) async throws -> SearchResult

    /// Autocomplete suggestions while typing.
    func suggestions(for query: String) async throws -> [String]

    /// Album with its tracks.
    func album(id: String) async throws -> Album

    /// Artist page: popular tracks and shelves.
    func artist(id: String) async throws -> ArtistPage

    /// Every release behind a "see all" link of an artist page.
    func releases(_ more: ArtistPage.More) async throws -> [SearchItem]

    /// Remote playlist with its tracks (first page).
    func playlist(id: String) async throws -> Playlist

    /// Directly playable audio stream for a track.
    ///
    /// Implementations cache URLs until they expire. Pass `forceRefresh: true` when
    /// the player got an HTTP error (403/410) on a cached URL.
    func stream(for trackID: String, forceRefresh: Bool) async throws -> StreamInfo

    /// Resolves stream URLs in advance (upcoming tracks, visible results). Best effort.
    func prefetch(_ trackIDs: [String]) async

    /// Radio started from a track: the seed first, then similar tracks.
    func radio(for trackID: String) async throws -> [Track]

    /// Prepares expensive one-time state (e.g. player JS) right after launch.
    func warmUp() async
}

extension MusicSourceService {
    func stream(for trackID: String) async throws -> StreamInfo {
        try await stream(for: trackID, forceRefresh: false)
    }

    func prefetch(_ trackIDs: [String]) async {}
    func warmUp() async {}
    func radio(for trackID: String) async throws -> [Track] { throw MusicSourceError.notFound }
}
