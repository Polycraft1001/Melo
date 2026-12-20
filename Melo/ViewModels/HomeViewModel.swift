import Foundation
import Observation

/// Home tab: greeting, recent plays, most played, quick picks.
@MainActor
@Observable
final class HomeViewModel {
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
    var playlists: [StoredPlaylist] { Array(library.playlists.prefix(8)) }

    var isEmpty: Bool { library.history.isEmpty && library.favorites.isEmpty && library.playlists.isEmpty }

    /// Search shortcuts shown when the library is still empty.
    static let suggestedSearches: [String] = [
        "Hits du moment", "Rap français", "Lo-fi", "Pop", "Électro", "Jazz", "Rock", "Afro",
    ]
}
