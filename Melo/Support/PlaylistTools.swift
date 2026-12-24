import Foundation

/// Pure helpers for a local playlist: sorting, filtering and export. Unit-tested.
enum PlaylistTools {
    enum SortOrder: String, CaseIterable, Identifiable, Sendable {
        case custom, title, artist, duration, recentlyAdded
        var id: Self { self }

        var label: String {
            switch self {
            case .custom: String(localized: "Ordre de la playlist")
            case .title: String(localized: "Titre")
            case .artist: String(localized: "Artiste")
            case .duration: String(localized: "Durée")
            case .recentlyAdded: String(localized: "Ajout récent")
            }
        }
    }

    struct Row: Equatable, Sendable {
        var index: Int          // position in the playlist order
        var track: Track
        var addedAt: Date
    }

    /// Filters by title, artist or album (accents and case ignored), then sorts.
    /// Sorting is stable: ties keep the playlist order.
    static func arrange(_ rows: [Row], order: SortOrder, filter: String) -> [Row] {
        let needle = filter.trimmingCharacters(in: .whitespaces)
        let filtered = needle.isEmpty ? rows : rows.filter { row in
            [row.track.title, row.track.artistName, row.track.albumTitle ?? ""].contains {
                $0.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            }
        }
        func compare(_ a: Row, _ b: Row) -> Bool? {
            switch order {
            case .custom: return nil
            case .title: return text(a.track.title, b.track.title)
            case .artist: return text(a.track.artistName, b.track.artistName) ?? text(a.track.title, b.track.title)
            case .duration:
                let (da, db) = (a.track.duration ?? .infinity, b.track.duration ?? .infinity)
                return da == db ? nil : da < db
            case .recentlyAdded: return a.addedAt == b.addedAt ? nil : a.addedAt > b.addedAt
            }
        }
        return filtered.sorted { a, b in compare(a, b) ?? (a.index < b.index) }
    }

    private static func text(_ a: String, _ b: String) -> Bool? {
        switch a.compare(b, options: [.caseInsensitive, .diacriticInsensitive, .numeric], locale: .current) {
        case .orderedAscending: true
        case .orderedDescending: false
        case .orderedSame: nil
        }
    }

    // MARK: Export

    enum ExportFormat: String, CaseIterable, Identifiable, Sendable {
        case text, csv, youtubeMusic
        var id: Self { self }
        var label: String {
            switch self {
            case .text: String(localized: "Texte (Artiste - Titre)")
            case .csv: String(localized: "CSV")
            case .youtubeMusic: String(localized: "Lien YouTube Music")
            }
        }
        var fileExtension: String { self == .csv ? "csv" : "txt" }
    }

    /// Text that the import screen can read back (text list and CSV round-trip).
    static func export(_ tracks: [Track], name: String, format: ExportFormat) -> String {
        switch format {
        case .text:
            return tracks.map { $0.artistName.isEmpty ? $0.title : "\($0.artistName) - \($0.title)" }
                .joined(separator: "\n") + "\n"
        case .csv:
            let header = "Track Name,Artist Name(s),Album Name,Duration (ms),YouTube ID"
            let lines = tracks.map { track in
                [track.title, track.artistName, track.albumTitle ?? "",
                 track.duration.map { String(Int(($0 * 1000).rounded())) } ?? "", track.id]
                    .map(csvField).joined(separator: ",")
            }
            return ([header] + lines).joined(separator: "\n") + "\n"
        case .youtubeMusic:
            return youtubeMusicLinks(tracks).map(\.absoluteString).joined(separator: "\n") + "\n"
        }
    }

    /// `watch_videos?video_ids=` opens an untitled queue on YouTube; it accepts 50 ids per link.
    /// Files and tracks of the user's server are left out: they are not on YouTube.
    static func youtubeMusicLinks(_ tracks: [Track]) -> [URL] {
        let ids = tracks.filter { $0.shareURL != nil }.map(\.id)
        return stride(from: 0, to: ids.count, by: 50).compactMap { start in
            let list = ids[start..<min(start + 50, ids.count)].joined(separator: ",")
            return URL(string: "https://www.youtube.com/watch_videos?video_ids=\(list)")
        }
    }

    static func csvField(_ value: String) -> String {
        guard value.contains(where: { $0 == "," || $0 == "\"" || $0 == ";" || $0.isNewline }) else { return value }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    /// Safe file name for the share sheet.
    static func fileName(for name: String, format: ExportFormat) -> String {
        let cleaned = name.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>")).joined(separator: "-")
            .trimmingCharacters(in: .whitespaces)
        return "\(cleaned.isEmpty ? "Playlist" : cleaned).\(format.fileExtension)"
    }
}
