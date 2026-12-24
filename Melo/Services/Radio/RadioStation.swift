import Foundation
import os

/// Ids of stations, told apart from YouTube ids, which never contain a dot.
enum RadioID {
    static let prefix = "radio."

    static func isRadio(_ id: String) -> Bool { id.hasPrefix(prefix) }
    static func wrap(_ id: String) -> String { prefix + id }
    static func unwrap(_ id: String) -> String { isRadio(id) ? String(id.dropFirst(prefix.count)) : id }
}

/// Live station of the Radio Browser directory.
struct RadioStation: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var name: String
    var streamURL: URL
    var artworkURL: URL?
    var countryCode: String?
    var tags: [String] = []
    var codec: String?
    var bitrate: Int?

    var countryName: String? {
        countryCode.flatMap { $0.isEmpty ? nil : Locale.current.localizedString(forRegionCode: $0) }
    }

    /// What the player and the queue handle.
    var track: Track {
        Track(id: RadioID.wrap(id), title: name,
              artistName: [L("En direct"), countryName].compactMap { $0 }.joined(separator: " · "),
              artworkURL: artworkURL)
    }

    /// "France · pop, rock · MP3 128 kbit/s"
    var details: String {
        var parts = [countryName, tags.isEmpty ? nil : tags.prefix(2).joined(separator: ", ")].compactMap { $0 }
        if let codec, codec != "UNKNOWN" {
            parts.append(bitrate.map { $0 > 0 ? "\(codec) \($0) kbit/s" : codec } ?? codec)
        }
        return parts.joined(separator: " · ")
    }
}

/// Answer of the directory.
struct RadioBrowserStation: Decodable, Sendable {
    var stationuuid: String
    var name: String
    var url: String?
    var url_resolved: String?
    var favicon: String?
    var countrycode: String?
    var tags: String?
    var codec: String?
    var bitrate: Int?
    var hls: Int?

    private static let playableCodecs: Set<String> = ["MP3", "AAC", "AAC+"]

    /// `nil` when iOS could not play it: plain http, or a format AVPlayer does not read.
    var station: RadioStation? {
        let codec = (codec ?? "").uppercased()
        guard hls == 1 || Self.playableCodecs.contains(codec),
              let stream = Self.secureURL(url_resolved) ?? Self.secureURL(url) else { return nil }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        let tags = (tags ?? "").split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        return RadioStation(id: stationuuid, name: name, streamURL: stream, artworkURL: Self.secureURL(favicon),
                            countryCode: countrycode, tags: tags, codec: codec.isEmpty ? nil : codec, bitrate: bitrate)
    }

    private static func secureURL(_ text: String?) -> URL? {
        guard let text, let url = URL(string: text), url.scheme?.lowercased() == "https", url.host() != nil else { return nil }
        return url
    }
}

/// Stations already seen, readable from any thread: most plays need no request to the directory.
final class RadioRegistry: Sendable {
    static let shared = RadioRegistry()
    private let state = OSAllocatedUnfairLock<[String: RadioStation]>(initialState: [:])

    func remember(_ stations: [RadioStation]) {
        state.withLock { known in
            for station in stations { known[station.id] = station }
        }
    }

    func station(id: String) -> RadioStation? { state.withLock { $0[id] } }
}
