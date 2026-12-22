import Foundation

/// Offline `MusicSourceService` for SwiftUI previews and tests.
final class MockMusicSource: MusicSourceService {
    private let latency: Duration
    private let failure: MusicSourceError?
    private let tracks: [Track]

    /// - Parameters:
    ///   - latency: artificial delay, to preview loading states.
    ///   - failure: when set, every call throws it, to preview error states.
    init(latency: Duration = .zero, failure: MusicSourceError? = nil, tracks: [Track] = PreviewData.tracks) {
 self.latency = latency
        self.failure = failure
        self.tracks = tracks
    }

    func search(_ query: String, category: SearchCategory) async throws -> SearchResult {
        try await simulate()
 let needle = query.lowercased()
 let matching = tracks.filter {
     needle.isEmpty || $0.title.lowercased().contains(needle) || $0.artistName.lowercased().contains(needle)
        }
 return SearchResult(query: query, category: category,
       items: matching.map(SearchItem.track), continuation: nil)
    }

    func loadMore(after previous: SearchResult) async throws -> SearchResult {
 try await simulate()
        return .empty(query: previous.query, category: previous.category)
    }

    func artist(id: String) async throws -> ArtistPage {
 try await simulate()
        return PreviewData.artistPage
    }

    func releases(_ more: ArtistPage.More) async throws -> [SearchItem] {
        try await simulate()
 return [.album(PreviewData.album)]
    }

    func suggestions(for query: String) async throws -> [String] {
 try await simulate()
        return tracks.map(\.title).filter { $0.lowercased().hasPrefix(query.lowercased()) }
    }

    func album(id: String) async throws -> Album {
        try await simulate()
        return PreviewData.album
    }

    func playlist(id: String) async throws -> Playlist {
        try await simulate()
        return PreviewData.playlist
    }

    /// Seed first, then the other known tracks.
    func radio(for trackID: String) async throws -> [Track] {
        try await simulate()
        guard let seed = tracks.first(where: { $0.id == trackID }) else { throw MusicSourceError.notFound }
        return [seed] + tracks.filter { $0.id != trackID }
    }

    func stream(for trackID: String, forceRefresh: Bool) async throws -> StreamInfo {
        try await simulate()
        guard tracks.contains(where: { $0.id == trackID }) else { throw MusicSourceError.notFound }
        return StreamInfo(trackID: trackID, url: URL(string: "https://example.com/\(trackID).m4a")!)
    }

    private func simulate() async throws {
        if latency > .zero { try await Task.sleep(for: latency) }
        if let failure { throw failure }
    }
}
