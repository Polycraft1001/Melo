import Foundation

/// A remote playlist coming from the music source (YouTube / YouTube Music).
///
/// Local, user-created playlists are SwiftData models (`StoredPlaylist`) and live in
/// `Services/Storage`: the two are kept separate on purpose so that the network
/// layer never depends on persistence.
struct Playlist: Identifiable, Hashable, Codable, Sendable {
    /// Playlist id (`PL…`, `VL…`, `RD…` for radios, `OLAK…` for albums).
    let id: String
    var title: String
    var author: String?
    var trackCount: Int?
    var artworkURL: URL?
    /// Filled only when the playlist detail has been loaded.
    var tracks: [Track]?
}
