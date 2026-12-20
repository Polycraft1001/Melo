import Foundation
import SwiftData

/// One track inside a `StoredPlaylist`. The same song can appear twice.
@Model
final class PlaylistEntry {
    var position: Int
    var playlist: StoredPlaylist?
    var trackID: String
    var title: String
    var artistName: String
    var artistID: String?
    var albumTitle: String?
    var albumID: String?
    var duration: Double?
    var artworkURLString: String?
    var isExplicit: Bool
    var addedAt: Date

    init(track: Track, position: Int, addedAt: Date = .now) {
 self.position = position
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
