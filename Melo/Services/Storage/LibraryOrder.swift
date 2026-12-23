import SwiftUI

/// Order of the playlists in the library. Pinned ones always come first.
enum LibraryOrder: String, CaseIterable, Identifiable {
    case recent, created, name, trackCount

    var id: String { rawValue }

    var label: LocalizedStringKey {
        switch self {
        case .recent: "Modification récente"
        case .created: "Date de création"
        case .name: "Nom"
        case .trackCount: "Nombre de titres"
        }
    }

    @MainActor
    func arrange(_ playlists: [StoredPlaylist]) -> [StoredPlaylist] {
        playlists.sorted { first, second in
            if first.isPinned != second.isPinned { return first.isPinned }
            switch self {
            case .recent: return first.updatedAt > second.updatedAt
            case .created: return first.createdAt > second.createdAt
            case .name: return first.name.localizedStandardCompare(second.name) == .orderedAscending
            case .trackCount: return first.trackCount > second.trackCount
            }
        }
    }
}

extension LibraryRepository {
    func togglePin(_ playlist: StoredPlaylist) {
        playlist.isPinned.toggle()
        try? context.save()
        reloadAll()
    }
}
