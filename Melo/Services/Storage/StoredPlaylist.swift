import Foundation
import SwiftData

/// A user-created playlist.
@Model
final class StoredPlaylist {
    @Attribute(.unique) var playlistID: UUID
    var name: String
    /// The link it was imported from, when it can be read again ("Synchroniser").
    var sourceLink: String?
    /// Shown first in the library. The default value lets SwiftData migrate older stores.
    var isPinned: Bool = false
    var createdAt: Date
    var updatedAt: Date
    @Relationship(deleteRule: .cascade, inverse: \PlaylistEntry.playlist)
    var entries: [PlaylistEntry] = []

    init(name: String, playlistID: UUID = UUID(), createdAt: Date = .now) {
        self.playlistID = playlistID
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = createdAt
    }

    /// SwiftData relationships are unordered: `position` gives the user's order.
    var sortedEntries: [PlaylistEntry] {
        entries.sorted { $0.position < $1.position }
    }

    var tracks: [Track] { sortedEntries.map(\.track) }
    var trackCount: Int { entries.count }

    /// Up to 4 distinct covers, for the mosaic thumbnail.
    var artworkURLs: [URL] {
        var seen = Set<URL>()
        return sortedEntries.compactMap(\.track.artworkURL).filter { seen.insert($0).inserted }.prefix(4).map { $0 }
    }

    var totalDuration: TimeInterval {
        entries.compactMap(\.duration).reduce(0, +)
    }
}
