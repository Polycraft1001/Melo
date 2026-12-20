import Foundation
import Observation

/// Library tab: favorites, playlists and history.
@MainActor
@Observable
final class LibraryViewModel {
    enum Section: String, CaseIterable, Identifiable {
 case favorites, playlists, history
        var id: String { rawValue }
 var title: LocalizedStringResource {
     switch self {
     case .favorites: "Favoris"
     case .playlists: "Playlists"
     case .history: "Historique"
     }
 }
        var systemImage: String {
     switch self {
     case .favorites: "heart.fill"
     case .playlists: "music.note.list"
     case .history: "clock.arrow.circlepath"
     }
 }
    }

    let library: LibraryRepository

    var newPlaylistName = ""
    var isCreatingPlaylist = false
    var playlistToRename: StoredPlaylist?
    var renameText = ""
    var favoritesFilter = ""

    init(library: LibraryRepository) {
        self.library = library
    }

    var favorites: [Track] {
 let all = library.favorites.map(\.track)
 let filter = favoritesFilter.trimmingCharacters(in: .whitespaces)
 guard !filter.isEmpty else { return all }
 return all.filter {
     $0.title.localizedCaseInsensitiveContains(filter) || $0.artistName.localizedCaseInsensitiveContains(filter)
 }
    }

    var playlists: [StoredPlaylist] { library.playlists }

    /// History grouped by day, most recent first.
    var historyByDay: [(day: Date, entries: [HistoryEntry])] {
 let calendar = Calendar.current
        let groups = Dictionary(grouping: library.history) { calendar.startOfDay(for: $0.playedAt) }
 return groups.keys.sorted(by: >).map { ($0, groups[$0]!.sorted { $0.playedAt > $1.playedAt }) }
    }

    var recentlyPlayed: [Track] {
        var seen = Set<String>()
 return library.history.map(\.track).filter { seen.insert($0.id).inserted }
    }

    func count(for section: Section) -> Int {
 switch section {
 case .favorites: library.favorites.count
 case .playlists: library.playlists.count
 case .history: library.history.count
        }
    }

    // MARK: - Playlist actions

    func startCreatingPlaylist() {
        newPlaylistName = ""
 isCreatingPlaylist = true
    }

    @discardableResult
    func createPlaylist(with tracks: [Track] = []) -> StoredPlaylist {
        let playlist = library.createPlaylist(named: newPlaylistName, tracks: tracks)
        newPlaylistName = ""
        isCreatingPlaylist = false
        return playlist
    }

    func startRenaming(_ playlist: StoredPlaylist) {
 renameText = playlist.name
        playlistToRename = playlist
    }

    func confirmRename() {
 if let playlist = playlistToRename { library.renamePlaylist(playlist, to: renameText) }
 playlistToRename = nil
    }

    func delete(_ playlist: StoredPlaylist) {
        library.deletePlaylist(playlist)
    }

    func deletePlaylists(at offsets: IndexSet) {
        offsets.map { playlists[$0] }.forEach(library.deletePlaylist)
    }

    func removeFavorites(at offsets: IndexSet) {
 let tracks = offsets.map { favorites[$0] }
        tracks.forEach { library.setFavorite($0, false) }
    }

    func clearHistory() {
        library.clearHistory()
    }

    func removeHistory(_ entries: [HistoryEntry]) {
        library.removeHistory(entries)
    }
}
