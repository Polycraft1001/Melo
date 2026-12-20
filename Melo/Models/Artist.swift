import Foundation

/// An artist (YouTube Music channel).
struct Artist: Identifiable, Hashable, Codable, Sendable {
    /// YouTube Music browse id (usually starts with `UC`).
    let id: String
    var name: String
    var artworkURL: URL?
    /// Free-form subtitle returned by the source, e.g. "1,2 M d'abonnés".
    var subtitle: String?
}
