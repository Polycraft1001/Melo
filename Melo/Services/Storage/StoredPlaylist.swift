import Foundation
import SwiftData

/// A user-created playlist.
/// New properties are optional or have a default value, so that SwiftData migrates older stores.
@Model
final class StoredPlaylist {
    @Attribute(.unique) var playlistID: UUID
    var name: String
    /// The link it was imported from, when it can be read again ("Synchroniser").
    var sourceLink: String?
    /// Shown first in the library.
    var isPinned: Bool = false
    /// Description written by the user.
    var details: String?
    /// Folder of the library, by name.
    var folder: String?
    /// Every track is downloaded, including the ones added later.
    var autoDownload: Bool = false
    /// Cover chosen by the user (JPEG). The mosaic is used otherwise.
    @Attribute(.externalStorage) var coverData: Data?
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
