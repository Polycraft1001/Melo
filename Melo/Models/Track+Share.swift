import Foundation

extension Track {
    /// Prefix of the ids of files imported by the user. YouTube ids never contain it.
    static let localPrefix = "local-"

    var isLocal: Bool { id.hasPrefix(Self.localPrefix) }
    /// Track of the user's Navidrome or Jellyfin server.
    var isOnServer: Bool { ServerID.isServer(id) }

    /// Downloads only handle HLS (`AVAssetDownloadTask`): servers send plain files.
    var isDownloadable: Bool { !isLocal && !isOnServer }

    /// `nil` for a file or a server of the user, which has no public web page.
    var shareURL: URL? {
        isLocal || isOnServer ? nil : URL(string: "https://music.youtube.com/watch?v=\(id)")
    }
}
