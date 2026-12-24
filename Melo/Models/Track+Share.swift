import Foundation

extension Track {
    /// Prefix of the ids of files imported by the user. YouTube ids never contain it.
    static let localPrefix = "local-"

    var isLocal: Bool { id.hasPrefix(Self.localPrefix) }
    /// Track of the user's Navidrome or Jellyfin server.
    var isOnServer: Bool { ServerID.isServer(id) }
    /// Live radio station: no duration, no seeking, never in the history.
    var isLive: Bool { RadioID.isRadio(id) }

    /// Downloads only handle HLS (`AVAssetDownloadTask`): servers send plain files.
    var isDownloadable: Bool { !isLocal && !isOnServer && !isLive }

    /// `nil` for a file, a server or a station, which have no YouTube Music page.
    var shareURL: URL? {
        isLocal || isOnServer || isLive ? nil : URL(string: "https://music.youtube.com/watch?v=\(id)")
    }
}
