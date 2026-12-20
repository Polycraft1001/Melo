import Foundation

/// An album, EP or single.
struct Album: Identifiable, Hashable, Codable, Sendable {
    /// YouTube Music browse id (usually starts with `MPREb_`).
    let id: String
    var title: String
    var artistName: String
    var artistID: String?
    var year: String?
    var artworkURL: URL?
    /// Filled only when the album detail has been loaded.
    var tracks: [Track]?
}
