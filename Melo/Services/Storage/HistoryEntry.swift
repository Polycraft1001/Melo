import Foundation
import SwiftData

/// One listening event.
@Model
final class HistoryEntry {
    var playedAt: Date
    var trackID: String
    var title: String
    var artistName: String
    var artistID: String?
    var albumTitle: String?
    var albumID: String?
    var duration: Double?
    var artworkURLString: String?
    var isExplicit: Bool

    init(track: Track, playedAt: Date = .now) {
        self.playedAt = playedAt
 trackID = track.id
 title = track.title
 artistName = track.artistName
        artistID = track.artistID
        albumTitle = track.albumTitle
 albumID = track.albumID
 duration = track.duration
 artworkURLString = track.artworkURL?.absoluteString
        isExplicit = track.isExplicit
    }

    var track: Track {
 Track(id: trackID, title: title, artistName: artistName, artistID: artistID,
       albumTitle: albumTitle, albumID: albumID, duration: duration,
       artworkURL: artworkURLString.flatMap(URL.init(string:)), isExplicit: isExplicit)
    }
}
