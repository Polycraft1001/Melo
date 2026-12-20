import Foundation

/// One item of a search result list.
enum SearchItem: Identifiable, Hashable, Sendable {
    case track(Track)
    case artist(Artist)
    case album(Album)
    case playlist(Playlist)

    /// Prefixed so that an artist and a track can never collide in a `ForEach`.
    var id: String {
        switch self {
 case .track(let track): "track:\(track.id)"
 case .artist(let artist): "artist:\(artist.id)"
        case .album(let album): "album:\(album.id)"
        case .playlist(let playlist): "playlist:\(playlist.id)"
        }
    }
}

/// A page of search results.
///
/// `continuation` is the opaque token returned by InnerTube: pass it back to the
/// source to get the next page. `nil` means there is nothing more to load.
struct SearchResult: Sendable {
    var query: String
    var category: SearchCategory
    var items: [SearchItem]
    var continuation: String?

    var hasMore: Bool { continuation != nil }
    var isEmpty: Bool { items.isEmpty }

    var tracks: [Track] {
 items.compactMap { if case .track(let track) = $0 { track } else { nil } }
    }

    static func empty(query: String, category: SearchCategory) -> SearchResult {
 SearchResult(query: query, category: category, items: [], continuation: nil)
    }
}
