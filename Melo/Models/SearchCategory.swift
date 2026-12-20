import Foundation

/// Filters available in the search screen.
enum SearchCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case all
    case songs
    case videos
    case artists
    case albums
    case playlists

    var id: String { rawValue }

    /// Localized title displayed in the segmented filter.
    var title: LocalizedStringResource {
 switch self {
        case .all: "Tout"
        case .songs: "Titres"
        case .videos: "Vidéos"
 case .artists: "Artistes"
        case .albums: "Albums"
        case .playlists: "Playlists"
 }
    }
}
