import Foundation

extension Track {
    /// Prefix of the ids of files imported by the user. YouTube ids never contain it.
    static let localPrefix = "local-"

    var isLocal: Bool { id.hasPrefix(Self.localPrefix) }

    /// `nil` for a file of the user, which has no web page.
    var shareURL: URL? {
        isLocal ? nil : URL(string: "https://music.youtube.com/watch?v=\(id)")
    }
}
