import Foundation
import SwiftData

/// Complete copy of the library and settings, saved as one JSON file.
/// Audio (downloads and files of the user) is not included.
struct MeloBackup: Codable, Sendable {
    struct DatedTrack: Codable, Sendable {
        var track: Track
        var date: Date
    }

    struct Playlist: Codable, Sendable {
        var id: UUID
        var name: String
        var sourceLink: String?
        var isPinned: Bool
        var createdAt: Date
        var updatedAt: Date
        var entries: [DatedTrack]
        // Optional: missing from the first backups.
        var details: String?
        var folder: String?
        var autoDownload: Bool?
        var coverData: Data?
    }

    struct Summary: Equatable, Sendable {
        var favorites = 0
        var playlists = 0
        var plays = 0
    }

    enum BackupError: LocalizedError {
        case newerVersion

        var errorDescription: String? {
            String(localized: "Cette sauvegarde vient d'une version plus récente de Melo.")
        }
    }

    static let currentVersion = 1

    var version = MeloBackup.currentVersion
    var createdAt = Date.now
    var favorites: [DatedTrack]
    var playlists: [Playlist]
    var history: [DatedTrack]
    /// Property list, which keeps the exact type of each value.
    var settings: Data?

    // MARK: - File

    static func decode(_ data: Data) throws -> MeloBackup {
        let backup = try JSONDecoder().decode(MeloBackup.self, from: data)
        guard backup.version <= currentVersion else { throw BackupError.newerVersion }
        return backup
    }

    /// Temporary file with a dated name, for the share sheet.
    func writeFile() throws -> URL {
        let day = createdAt.formatted(.iso8601.year().month().day())
        let url = FileManager.default.temporaryDirectory.appending(path: "Melo-\(day).json")
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
        return url
    }

    // MARK: - Settings

    private static func isSetting(_ key: String) -> Bool {
        key.hasPrefix("appearance.") || key.hasPrefix("playback.") || key.hasPrefix("recommendations.")
            || key == "followedArtists" || key == "offline.wifiOnly" || key == "library.order"
    }

    static func settingsData(from defaults: UserDefaults) -> Data? {
        let values = defaults.dictionaryRepresentation().filter { isSetting($0.key) }
        return try? PropertyListSerialization.data(fromPropertyList: values, format: .xml, options: 0)
    }

    /// Only known keys are written, whatever the file contains.
    func applySettings(to defaults: UserDefaults) {
        guard let settings,
              let values = try? PropertyListSerialization.propertyList(from: settings, format: nil) as? [String: Any] else { return }
        for (key, value) in values where Self.isSetting(key) { defaults.set(value, forKey: key) }
    }
}

extension LibraryRepository {
    func makeBackup(settings defaults: UserDefaults = .standard) -> MeloBackup {
        MeloBackup(
            favorites: favorites.map { .init(track: $0.track, date: $0.addedAt) },
            playlists: playlists.map(Self.backup),
            history: plays(since: nil).map { .init(track: $0.track, date: $0.playedAt) },
            settings: MeloBackup.settingsData(from: defaults)
        )
    }

    private static func backup(_ playlist: StoredPlaylist) -> MeloBackup.Playlist {
        MeloBackup.Playlist(
            id: playlist.playlistID, name: playlist.name, sourceLink: playlist.sourceLink,
            isPinned: playlist.isPinned, createdAt: playlist.createdAt, updatedAt: playlist.updatedAt,
            entries: playlist.sortedEntries.map { .init(track: $0.track, date: $0.addedAt) },
            details: playlist.details, folder: playlist.folder,
            autoDownload: playlist.autoDownload, coverData: playlist.coverData)
    }

    /// Adds what is missing. Nothing already in the library is deleted, so restoring twice is harmless.
    @discardableResult
    func restore(_ backup: MeloBackup) throws -> MeloBackup.Summary {
        var summary = MeloBackup.Summary()

        var knownFavorites = favoriteIDs
        for favorite in backup.favorites where knownFavorites.insert(favorite.track.id).inserted {
            context.insert(FavoriteTrack(track: favorite.track, addedAt: favorite.date))
            summary.favorites += 1
        }

        for saved in backup.playlists {
            if let existing = playlist(withID: saved.id) {
                let known = Set(existing.entries.map(\.trackID))
                insert(saved.entries.filter { !known.contains($0.track.id) }, into: existing)
            } else {
                let playlist = StoredPlaylist(name: saved.name, playlistID: saved.id, createdAt: saved.createdAt)
                context.insert(playlist)
                playlist.sourceLink = saved.sourceLink
                playlist.isPinned = saved.isPinned
                playlist.details = saved.details
                playlist.folder = saved.folder
                playlist.autoDownload = saved.autoDownload ?? false
                playlist.coverData = saved.coverData
                insert(saved.entries, into: playlist)
                playlist.updatedAt = saved.updatedAt
                summary.playlists += 1
            }
        }

        func key(_ track: Track, _ date: Date) -> String { "\(track.id)|\(date.timeIntervalSinceReferenceDate)" }
        var knownPlays = Set(plays(since: nil).map { key($0.track, $0.playedAt) })
        for play in backup.history where knownPlays.insert(key(play.track, play.date)).inserted {
            context.insert(HistoryEntry(track: play.track, playedAt: play.date))
            summary.plays += 1
        }

        do {
            try context.save()
        } catch {
            context.rollback()
            reloadAll()
            throw error
        }
        reloadAll()
        return summary
    }

    private func insert(_ entries: [MeloBackup.DatedTrack], into playlist: StoredPlaylist) {
        var position = (playlist.entries.map(\.position).max() ?? -1) + 1
        for saved in entries {
            let entry = PlaylistEntry(track: saved.track, position: position, addedAt: saved.date)
            context.insert(entry)
            playlist.entries.append(entry)
            position += 1
        }
    }
}
