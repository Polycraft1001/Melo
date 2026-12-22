import Foundation

/// A resolved, directly playable audio stream.
///
/// YouTube stream URLs are signed and expire after a few hours (`expire` query
/// parameter). The player must check `isExpired` before reusing one and ask the
/// source for a fresh URL when needed.
struct StreamInfo: Hashable, Sendable {
    let trackID: String
    let url: URL
    let expiresAt: Date
    var mimeType: String?
    var bitrate: Int?
    /// YouTube's loudness of the track relative to its target, in dB (positive: louder). Used for normalisation.
    var loudnessDB: Double?

    /// Safety margin so we never start a track with a URL about to die.
    static let expirationMargin: TimeInterval = 5 * 60

    /// Fallback lifetime when the URL carries no `expire` parameter.
    static let defaultLifetime: TimeInterval = 5 * 60 * 60

    init(trackID: String, url: URL, expiresAt: Date? = nil,
         mimeType: String? = nil, bitrate: Int? = nil, loudnessDB: Double? = nil, now: Date = .now) {
        self.trackID = trackID
 self.url = url
        self.expiresAt = expiresAt
     ?? Self.expirationDate(from: url)
            ?? now.addingTimeInterval(Self.defaultLifetime)
 self.mimeType = mimeType
 self.bitrate = bitrate
        self.loudnessDB = loudnessDB
    }

    func isExpired(at date: Date = .now) -> Bool {
 date.addingTimeInterval(Self.expirationMargin) >= expiresAt
    }

    /// Reads the Unix timestamp of the `expire` query item, if any.
    static func expirationDate(from url: URL) -> Date? {
        guard
     let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
     let value = components.queryItems?.first(where: { $0.name == "expire" })?.value,
     let timestamp = TimeInterval(value)
        else { return nil }
 return Date(timeIntervalSince1970: timestamp)
    }
}
