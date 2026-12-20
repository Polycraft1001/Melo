import Foundation
import SwiftData

/// Persisted copy of a `Track` (SwiftData models cannot store our struct directly
/// in a migration-friendly way, so the fields are flattened).
@Model
final class FavoriteTrack {
    @Attribute(.unique) var trackID: String
    var title: String
    var artistName: String
    var artistID: String?
    var albumTitle: String?
    var albumID: String?
    var duration: Double?
    var artworkURLString: String?
    var isExplicit: Bool
    var addedAt: Date

    init(track: Track, addedAt: Date = .now) {
        trackID = track.id
 title = track.title
        artistName = track.artistName
 artistID = track.artistID
 albumTitle = track.albumTitle
 albumID = track.albumID
        duration = track.duration
        artworkURLString = track.artworkURL?.absoluteString
 isExplicit = track.isExplicit
        self.addedAt = addedAt
    }

    var track: Track {
 Track(id: trackID, title: title, artistName: artistName, artistID: artistID,
       albumTitle: albumTitle, albumID: albumID, duration: duration,
       artworkURL: artworkURLString.flatMap(URL.init(string:)), isExplicit: isExplicit)
    }
}
