import Foundation
import Observation

/// Home tab: greeting, shortcuts, shelves.
@MainActor
@Observable
final class HomeViewModel {
    /// Tiles of the 2-column shortcut grid at the top of Home.
    enum Shortcut: Identifiable {
        case favorites
 case playlist(StoredPlaylist)
        case track(Track)

        var id: String {
     switch self {
     case .favorites: "favorites"
     case .playlist(let playlist): "playlist:\(playlist.playlistID)"
     case .track(let track): "track:\(track.id)"
     }
 }
    }

    @ObservationIgnored private let library: LibraryRepository

    init(library: LibraryRepository) {
        self.library = library
    }

    var greeting: LocalizedStringResource {
 switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: "Bonjour"
 case 12..<18: "Bon après-midi"
        default: "Bonsoir"
 }
    }

    /// Distinct tracks, most recent first.
    var recentTracks: [Track] {
 var seen = Set<String>()
 return library.history.map(\.track).filter { seen.insert($0.id).inserted }.prefix(12).map { $0 }
    }

    /// Most played tracks over the stored history.
    var topTracks: [Track] {
        let counts = Dictionary(grouping: library.history, by: \.trackID)
 return counts.values
     .filter { $0.count > 1 }
     .sorted { $0.count > $1.count }
     .prefix(8)
     .compactMap { $0.first?.track }
    }

    var favorites: [Track] { library.favorites.prefix(10).map(\.track) }
    var favoritesCount: Int { library.favorites.count }
    var playlists: [StoredPlaylist] { Array(library.playlists.prefix(8)) }

    /// Liked songs, then playlists, then recent tracks: up to 8 tiles (even count).
    var shortcuts: [Shortcut] {
 var items: [Shortcut] = []
 if !library.favorites.isEmpty { items.append(.favorites) }
 items += library.playlists.prefix(3).map(Shortcut.playlist)
 let used = 8 - items.count
        items += recentTracks.prefix(max(used, 0)).map(Shortcut.track)
 if items.count % 2 == 1, items.count > 1 { items.removeLast() }
 return items
    }

    var isEmpty: Bool { library.history.isEmpty && library.favorites.isEmpty && library.playlists.isEmpty }

    var browseCategories: [BrowseCategory] { BrowseCategory.all }
}
