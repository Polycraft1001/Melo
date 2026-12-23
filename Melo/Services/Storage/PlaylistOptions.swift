import Foundation

extension LibraryRepository {
    /// Names of the folders in use. A folder exists as long as it contains a playlist.
    var folders: [String] {
        Set(playlists.compactMap(\.folder)).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    /// An empty name takes the playlist out of its folder.
    func move(_ playlist: StoredPlaylist, toFolder name: String?) {
        let name = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        playlist.folder = name.isEmpty ? nil : String(name.prefix(60))
        saveOptions()
    }

    func setAutoDownload(_ enabled: Bool, of playlist: StoredPlaylist) {
        playlist.autoDownload = enabled
        saveOptions()
    }

    func setDetails(_ details: String, coverData: Data?, of playlist: StoredPlaylist) {
        let details = details.trimmingCharacters(in: .whitespacesAndNewlines)
        playlist.details = details.isEmpty ? nil : String(details.prefix(500))
        playlist.coverData = coverData
        saveOptions()
    }

    private func saveOptions() {
        try? context.save()
        reloadAll()
    }
}
