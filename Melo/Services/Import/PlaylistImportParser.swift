import Foundation

/// A track read from another service, before it is matched on YouTube Music.
struct ImportedTrack: Hashable, Sendable, Identifiable {
    let id = UUID()
    var title: String
    var artist: String
    var duration: TimeInterval?

    /// Query used to find the track on YouTube Music.
    var searchQuery: String { artist.isEmpty ? title : "\(artist) \(title)" }

    static func == (lhs: Self, rhs: Self) -> Bool {
 lhs.title == rhs.title && lhs.artist == rhs.artist && lhs.duration == rhs.duration
    }
    func hash(into hasher: inout Hasher) {
 hasher.combine(title); hasher.combine(artist); hasher.combine(duration)
    }
}

/// Where a pasted link or text comes from.
enum ImportSource: Equatable, Sendable {
    case youtubePlaylist(id: String)
    case spotify(kind: String, id: String)   // "playlist" or "album"
    case deezerPlaylist(id: String)
    case deezerShortLink(URL)
    case text(String)

    var displayName: String {
 switch self {
        case .youtubePlaylist: "YouTube"
        case .spotify: "Spotify"
        case .deezerPlaylist, .deezerShortLink: "Deezer"
        case .text: String(localized: "Liste de titres")
        }
    }

    /// Recognizes YouTube, YouTube Music, Spotify and Deezer links; anything else is a text list.
    static func detect(_ input: String) -> ImportSource? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.hasPrefix("spotify:") {
     let parts = trimmed.split(separator: ":").map(String.init)
     if parts.count == 3, ["playlist", "album"].contains(parts[1]) { return .spotify(kind: parts[1], id: parts[2]) }
        }
        // A single line that looks like a URL.
        if !trimmed.contains("\n"),
    let url = URL(string: trimmed.hasPrefix("http") ? trimmed : "https://" + trimmed),
           let host = url.host?.lowercased(), host.contains(".") {
     let path = url.pathComponents.filter { $0 != "/" }
     let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
     if host.hasSuffix("youtube.com") || host == "youtu.be" {
  if let list = query.first(where: { $0.name == "list" })?.value, !list.isEmpty { return .youtubePlaylist(id: list) }
     } else if host.hasSuffix("spotify.com") {
  // open.spotify.com/(intl-fr/)(embed/)playlist/{id}
  for kind in ["playlist", "album"] {
      if let index = path.firstIndex(of: kind), index + 1 < path.count { return .spotify(kind: kind, id: path[index + 1]) }
  }
     } else if host.hasSuffix("deezer.com") {
  if let index = path.firstIndex(of: "playlist"), index + 1 < path.count { return .deezerPlaylist(id: path[index + 1]) }
     } else if host == "deezer.page.link" || host == "link.deezer.com" {
  return .deezerShortLink(url)
     }
 }
        return .text(trimmed)
    }
}

/// Parsers for every source. Pure functions, unit-tested on fixtures.
enum PlaylistImportParser {
    struct Parsed: Equatable, Sendable {
 var name: String
        var tracks: [ImportedTrack]
 /// The source shows at most this many tracks (Spotify embed: 100).
 var mayBeTruncated = false
    }

    // MARK: Spotify (embed page, `__NEXT_DATA__`)

    static let spotifyEmbedLimit = 100

    static func spotifyEmbed(html: String) throws -> Parsed {
 guard let start = html.range(of: #"<script id="__NEXT_DATA__" type="application/json">"#),
       let end = html.range(of: "</script>", range: start.upperBound..<html.endIndex),
       let root = try? JSONSerialization.jsonObject(with: Data(html[start.upperBound..<end.lowerBound].utf8)),
       let entity = JSONNode(root)["props"]["pageProps"]["state"]["data"]["entity"].value as? [String: Any]
        else { throw MusicSourceError.decoding }

 let list = (entity["trackList"] as? [[String: Any]]) ?? []
        let tracks: [ImportedTrack] = list.compactMap { item in
     guard let title = item["title"] as? String, !title.isEmpty else { return nil }
     let duration = (item["duration"] as? Double).map { $0 / 1000 }
     return ImportedTrack(title: title, artist: (item["subtitle"] as? String) ?? "", duration: duration)
 }
 guard !tracks.isEmpty else { throw MusicSourceError.notFound }
        let name = (entity["name"] as? String) ?? (entity["title"] as? String) ?? "Spotify"
        return Parsed(name: name, tracks: tracks, mayBeTruncated: tracks.count >= spotifyEmbedLimit)
    }

    // MARK: Deezer (public API)

    static func deezerPlaylistName(_ data: Data) throws -> String {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw MusicSourceError.decoding }
 if root["error"] != nil { throw MusicSourceError.notFound }
 return root["title"] as? String ?? "Deezer"
    }

    /// One page of `/playlist/{id}/tracks`. Returns the tracks and the next page URL.
    static func deezerTracksPage(_ data: Data) throws -> (tracks: [ImportedTrack], next: URL?) {
 guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw MusicSourceError.decoding }
        if root["error"] != nil { throw MusicSourceError.notFound }
 let items = root["data"] as? [[String: Any]] ?? []
        let tracks: [ImportedTrack] = items.compactMap { item in
     guard let title = item["title"] as? String else { return nil }
     let artist = (item["artist"] as? [String: Any])?["name"] as? String ?? ""
     return ImportedTrack(title: title, artist: artist, duration: item["duration"] as? Double)
 }
        return (tracks, (root["next"] as? String).flatMap(URL.init(string:)))
    }

    // MARK: Text ("Artist - Title" per line)

    static func textList(_ text: String) -> [ImportedTrack] {
        text.split(whereSeparator: \.isNewline).compactMap { raw in
     var line = raw.trimmingCharacters(in: .whitespaces)
     // Strip list markers: "1.", "1)", "-", "•", "*".
     if let match = line.firstMatch(of: /^(\d+[.)]|[-•*])\s+/) { line.removeSubrange(match.range) }
     guard !line.isEmpty else { return nil }
     for separator in [" – ", " — ", " - ", " | "] {
  if let range = line.range(of: separator) {
      let artist = line[..<range.lowerBound].trimmingCharacters(in: .whitespaces)
      let title = line[range.upperBound...].trimmingCharacters(in: .whitespaces)
      if !artist.isEmpty, !title.isEmpty { return ImportedTrack(title: title, artist: artist) }
  }
     }
     return ImportedTrack(title: line, artist: "")
        }
    }
}

/// Picks the best YouTube Music result for an imported track.
enum TrackMatcher {
    /// Score in 0...1. Title similarity matters most, then artist, then duration.
    static func score(_ candidate: Track, for wanted: ImportedTrack) -> Double {
 let title = similarity(normalize(candidate.title), normalize(wanted.title))
 let artist = wanted.artist.isEmpty ? 0.5 : similarity(normalize(candidate.artistName), normalize(wanted.artist))
        var durationScore = 0.5
        if let a = candidate.duration, let b = wanted.duration {
     let delta = abs(a - b)
     durationScore = delta <= 3 ? 1 : delta <= 10 ? 0.7 : delta <= 30 ? 0.3 : 0
        }
 return title * 0.55 + artist * 0.3 + durationScore * 0.15
    }

    static func best(_ candidates: [Track], for wanted: ImportedTrack) -> (track: Track, score: Double)? {
        candidates.prefix(5)
     .map { ($0, score($0, for: wanted)) }
     .max { $0.1 < $1.1 }
    }

    /// Lowercase, no accents, no "(feat. …)" / "- Remastered" noise, letters and digits only.
    static func normalize(_ text: String) -> String {
 var value = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
 value = value.replacing(/\s*[\(\[](feat|ft|with|avec)[^\)\]]*[\)\]]/.ignoresCase(), with: "")
 value = value.replacing(/\s+-\s+.*(remaster|version|live|edit|mix).*$/.ignoresCase(), with: "")
        return value.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || $0 == " " }
     .map(String.init).joined()
     .split(separator: " ").joined(separator: " ")
    }

    /// Word overlap (Dice coefficient), robust to word order and extra words.
    static func similarity(_ a: String, _ b: String) -> Double {
 if a == b { return a.isEmpty ? 0 : 1 }
 let wa = Set(a.split(separator: " ")), wb = Set(b.split(separator: " "))
 guard !wa.isEmpty, !wb.isEmpty else { return 0 }
        let common = Double(wa.intersection(wb).count)
        var score = 2 * common / Double(wa.count + wb.count)
        if a.contains(b) || b.contains(a) { score = max(score, 0.85) }
        return score
    }
}
