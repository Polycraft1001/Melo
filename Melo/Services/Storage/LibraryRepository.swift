import Foundation
import Observation
import SwiftData

/// Read/write access to the local library (favorites, playlists, history).
///
/// Keeps observable, already-sorted arrays so views update automatically
/// after every change. Libraries are small, so reloading after a write is cheap.
@MainActor
@Observable
final class LibraryRepository {
    private(set) var favorites: [FavoriteTrack] = []
    private(set) var favoriteIDs: Set<String> = []
    private(set) var playlists: [StoredPlaylist] = []
    private(set) var history: [HistoryEntry] = []
    private(set) var lastError: String?

    @ObservationIgnored let context: ModelContext

    static let historyDisplayLimit = 300
    /// Enough for a year of listening in the recap; small in tests.
    static let historyStorageLimit = 20_000
    @ObservationIgnored let historyStorageLimit: Int
    /// The same track replayed within this delay is not logged twice.
    static let historyDedupInterval: TimeInterval = 60

    init(context: ModelContext, historyStorageLimit: Int = LibraryRepository.historyStorageLimit) {
        self.historyStorageLimit = historyStorageLimit
        self.context = context
        reloadAll()
    }

    // MARK: - Favorites

    func isFavorite(_ trackID: String) -> Bool {
        favoriteIDs.contains(trackID)
    }

    func toggleFavorite(_ track: Track) {
        setFavorite(track, !isFavorite(track.id))
    }

    func setFavorite(_ track: Track, _ favorite: Bool) {
        if favorite {
     guard !isFavorite(track.id) else { return }
     context.insert(FavoriteTrack(track: track))
 } else {
     let id = track.id
     let matches = (try? context.fetch(FetchDescriptor<FavoriteTrack>(predicate: #Predicate { $0.trackID == id }))) ?? []
     matches.forEach(context.delete)
 }
        save()
 reloadFavorites()
    }

    func removeFavorites(_ items: [FavoriteTrack]) {
 items.forEach(context.delete)
        save()
        reloadFavorites()
    }

    // MARK: - Playlists

    @discardableResult
    func createPlaylist(named name: String, tracks: [Track] = []) -> StoredPlaylist {
        let playlist = StoredPlaylist(name: Self.cleanName(name))
        context.insert(playlist)
 append(tracks, to: playlist)
        save()
        reloadPlaylists()
        return playlist
    }

    func renamePlaylist(_ playlist: StoredPlaylist, to name: String) {
        let name = Self.cleanName(name)
        guard name != playlist.name else { return }
        playlist.name = name
        playlist.updatedAt = .now
        save()
 reloadPlaylists()
    }

    func deletePlaylist(_ playlist: StoredPlaylist) {
        context.delete(playlist)
        save()
 reloadPlaylists()
    }

    func add(_ tracks: [Track], to playlist: StoredPlaylist) {
        append(tracks, to: playlist)
 save()
 reloadPlaylists()
    }

    /// Adds only the tracks not already in the playlist (nor repeated in `tracks`).
    /// Returns how many were added.
    @discardableResult
    func addMissing(_ tracks: [Track], to playlist: StoredPlaylist) -> Int {
        var known = Set(playlist.entries.map(\.trackID))
        let missing = tracks.filter { known.insert($0.id).inserted }
        add(missing, to: playlist)
 return missing.count
    }

    func setSourceLink(_ link: String, of playlist: StoredPlaylist) {
        guard playlist.sourceLink != link else { return }
        playlist.sourceLink = link
 save()
    }

    /// Entries that repeat an earlier track of the playlist (same YouTube id), in playlist order.
    func duplicateEntries(in playlist: StoredPlaylist) -> [PlaylistEntry] {
        var seen = Set<String>()
        return playlist.sortedEntries.filter { !seen.insert($0.trackID).inserted }
    }

    /// Removes repeated tracks, keeping the first occurrence. Returns how many were removed.
    @discardableResult
    func removeDuplicates(in playlist: StoredPlaylist) -> Int {
        let duplicates = duplicateEntries(in: playlist)
        guard !duplicates.isEmpty else { return 0 }
 removeEntries(duplicates, from: playlist)
        return duplicates.count
    }

    func removeEntries(_ entries: [PlaylistEntry], from playlist: StoredPlaylist) {
        let ids = Set(entries.map(\.persistentModelID))
        for entry in playlist.entries where ids.contains(entry.persistentModelID) {
     context.delete(entry)
 }
        playlist.entries.removeAll { ids.contains($0.persistentModelID) }
 reindex(playlist.sortedEntries)
        playlist.updatedAt = .now
        save()
 reloadPlaylists()
    }

    func moveEntries(in playlist: StoredPlaylist, fromOffsets source: IndexSet, toOffset destination: Int) {
 var ordered = playlist.sortedEntries
        ordered.moveElements(fromOffsets: source, toOffset: destination)
 reindex(ordered)
 playlist.updatedAt = .now
        save()
 reloadPlaylists()
    }

    func playlist(withID id: UUID) -> StoredPlaylist? {
 playlists.first { $0.playlistID == id }
    }

    private func append(_ tracks: [Track], to playlist: StoredPlaylist) {
 guard !tracks.isEmpty else { return }
 var position = (playlist.entries.map(\.position).max() ?? -1) + 1
 for track in tracks {
     let entry = PlaylistEntry(track: track, position: position)
     context.insert(entry)
     playlist.entries.append(entry)
     position += 1
 }
        playlist.updatedAt = .now
    }

    private func reindex(_ ordered: [PlaylistEntry]) {
        for (index, entry) in ordered.enumerated() where entry.position != index {
     entry.position = index
 }
    }

    private static func cleanName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
 return trimmed.isEmpty ? String(localized: "Nouvelle playlist") : String(trimmed.prefix(100))
    }

    // MARK: - History

    func recordPlay(_ track: Track, at date: Date = .now) {
 if let last = history.first, last.trackID == track.id,
    date.timeIntervalSince(last.playedAt) < Self.historyDedupInterval {
     return
        }
        context.insert(HistoryEntry(track: track, playedAt: date))
 pruneHistory()
        save()
 reloadHistory()
    }

    func removeHistory(_ entries: [HistoryEntry]) {
        entries.forEach(context.delete)
 save()
        reloadHistory()
    }

    func clearHistory() {
 do {
     try context.delete(model: HistoryEntry.self)
        } catch {
     lastError = error.localizedDescription
        }
 save()
        reloadHistory()
    }

    /// Every stored play since `start` (not limited to the 300 displayed), for the recap.
    func plays(since start: Date?) -> [ListeningRecap.Play] {
        var descriptor = FetchDescriptor<HistoryEntry>(sortBy: [SortDescriptor(\.playedAt, order: .reverse)])
 if let start { descriptor.predicate = #Predicate { $0.playedAt >= start } }
        return fetch(descriptor).map { ListeningRecap.Play(track: $0.track, playedAt: $0.playedAt) }
    }

    private func pruneHistory() {
 let total = (try? context.fetchCount(FetchDescriptor<HistoryEntry>())) ?? 0
        let overflowCount = total - historyStorageLimit
 guard overflowCount > 0 else { return }
 // Oldest first, explicit limit (SwiftData ignores fetchOffset without a fetchLimit).
        var descriptor = FetchDescriptor<HistoryEntry>(sortBy: [SortDescriptor(\.playedAt, order: .forward)])
        descriptor.fetchLimit = overflowCount
        let overflow = (try? context.fetch(descriptor)) ?? []
        overflow.forEach(context.delete)
    }

    // MARK: - Loading

    func reloadAll() {
 reloadFavorites()
 reloadPlaylists()
 reloadHistory()
    }

    private func reloadFavorites() {
 favorites = fetch(FetchDescriptor<FavoriteTrack>(sortBy: [SortDescriptor(\.addedAt, order: .reverse)]))
        favoriteIDs = Set(favorites.map(\.trackID))
    }

    private func reloadPlaylists() {
 playlists = fetch(FetchDescriptor<StoredPlaylist>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))
    }

    private func reloadHistory() {
 var descriptor = FetchDescriptor<HistoryEntry>(sortBy: [SortDescriptor(\.playedAt, order: .reverse)])
 descriptor.fetchLimit = Self.historyDisplayLimit
        history = fetch(descriptor)
    }

    private func fetch<T: PersistentModel>(_ descriptor: FetchDescriptor<T>) -> [T] {
        do {
     return try context.fetch(descriptor)
        } catch {
     lastError = error.localizedDescription
     return []
 }
    }

    private func save() {
        do {
     try context.save()
     lastError = nil
        } catch {
     lastError = error.localizedDescription
        }
    }
}
