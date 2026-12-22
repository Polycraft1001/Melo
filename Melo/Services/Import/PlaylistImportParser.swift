import Foundation

/// A track read from another service, before it is matched on YouTube Music.
struct ImportedTrack: Hashable, Sendable, Identifiable {
    let id = UUID()
    var title: String
    var artist: String
    var duration: TimeInterval?
    /// International code of the recording, when the source gives it (Deezer, SoundCloud, CSV).
    /// Searching it on YouTube Music finds the exact recording more reliably than the title.
    var isrc: String?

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
    case appleMusic(URL)  // music.apple.com/…/playlist|album/…
    case soundCloud(URL)  // soundcloud.com/{user}/sets/{name}
    case text(String)

    var displayName: String {
 switch self {
        case .youtubePlaylist: "YouTube"
        case .spotify: "Spotify"
        case .deezerPlaylist, .deezerShortLink: "Deezer"
        case .appleMusic: "Apple Music"
        case .soundCloud: "SoundCloud"
        case .text: String(localized: "Liste de titres")
        }
    }

    /// A link that can be read again later (used to synchronise a playlist).
    var isLink: Bool {
        if case .text = self { return false }
        return true
    }

    /// Recognizes YouTube, YouTube Music, Spotify, Deezer, Apple Music and SoundCloud links; anything else is a text list.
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
     } else if host == "music.apple.com" || host == "itunes.apple.com" {
  if path.contains("playlist") || path.contains("album") { return .appleMusic(url) }
     } else if host.hasSuffix("soundcloud.com") {
  if path.count >= 3, path[1] == "sets" { return .soundCloud(url) }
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

    // MARK: Spotify (> 100 tracks: anonymous token + pathfinder `fetchPlaylist`)

    /// Anonymous web-player token carried by the embed page (`settings.session.accessToken`).
    static func spotifyEmbedToken(html: String) -> String? {
 guard let start = html.range(of: #"<script id="__NEXT_DATA__" type="application/json">"#),
       let end = html.range(of: "</script>", range: start.upperBound..<html.endIndex),
       let root = try? JSONSerialization.jsonObject(with: Data(html[start.upperBound..<end.lowerBound].utf8))
        else { return nil }
        return JSONNode(root)["props"]["pageProps"]["state"]["settings"]["session"]["accessToken"].string
    }

    /// URL of the web-player bundle listed by `open.spotify.com`.
    static func spotifyWebPlayerBundle(html: String) -> URL? {
        firstMatch(#"https://[^"']+/web-player/web-player\.[0-9a-f]+\.js"#, in: html).flatMap(URL.init(string:))
    }

    /// Persisted-query hash declared in the bundle as `"fetchPlaylist","query","<sha256>"`.
    static func spotifyFetchPlaylistHash(bundle: String) -> String? {
 guard let match = firstMatch(#""fetchPlaylist","query","[0-9a-f]{64}""#, in: bundle) else { return nil }
 return String(match.dropLast().suffix(64))
    }

    struct SpotifyPage: Equatable, Sendable {
        var name: String?
        var tracks: [ImportedTrack]
        /// Number of items read in this page (unavailable rows included), to advance the offset.
        var itemCount: Int
        var totalCount: Int
    }

    /// One page of `data.playlistV2` (name, `content.items[].itemV2.data`, `content.totalCount`).
    static func spotifyPathfinderPage(_ data: Data) throws -> SpotifyPage {
        let root = try JSONNode(data: data)
        let playlist = root["data"]["playlistV2"]
        let content = playlist["content"]
 guard content.exists else { throw MusicSourceError.decoding }
        let items = content["items"].array
        let tracks: [ImportedTrack] = items.compactMap { item in
     let track = item["itemV2"]["data"]
     guard let title = track["name"].string, !title.isEmpty else { return nil }
     let artists = track["artists"]["items"].array.compactMap { $0["profile"]["name"].string }
     let ms = track["trackDuration"]["totalMilliseconds"].value as? Double
     return ImportedTrack(title: title, artist: artists.joined(separator: ", "), duration: ms.map { $0 / 1000 })
        }
 let total = (content["totalCount"].value as? Int) ?? items.count
        return SpotifyPage(name: playlist["name"].string, tracks: tracks, itemCount: items.count, totalCount: total)
    }

    private static func firstMatch(_ pattern: String, in text: String) -> String? {
        guard let range = text.range(of: pattern, options: .regularExpression) else { return nil }
        return String(text[range])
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
     let isrc = (item["isrc"] as? String).flatMap { $0.isEmpty ? nil : $0 }
     return ImportedTrack(title: title, artist: artist, duration: item["duration"] as? Double, isrc: isrc)
 }
        return (tracks, (root["next"] as? String).flatMap(URL.init(string:)))
    }

    // MARK: Apple Music (public page, `serialized-server-data`)

    static func appleMusicPage(html: String) throws -> Parsed {
        guard let start = html.range(of: #"<script type="application/json" id="serialized-server-data">"#),
       let end = html.range(of: "</script>", range: start.upperBound..<html.endIndex)
        else { throw MusicSourceError.decoding }
        let root = try JSONNode(data: Data(html[start.upperBound..<end.lowerBound].utf8))
        let sections = root.findAll("sections").first?.array ?? []
        let items = sections.filter { $0["itemKind"].string == "trackLockup" }.flatMap { $0["items"].array }
 let tracks: [ImportedTrack] = items.compactMap { item in
     guard let title = item["title"].string, !title.isEmpty else { return nil }
     let ms = item["duration"].value as? Double
     return ImportedTrack(title: title, artist: item["artistName"].string ?? "", duration: ms.map { $0 / 1000 })
        }
 guard !tracks.isEmpty else { throw MusicSourceError.notFound }
        let header = sections.first { $0["itemKind"].string == "containerDetailHeaderLockup" }?["items"][0]
        return Parsed(name: header?["title"].string ?? "Apple Music", tracks: tracks)
    }

    // MARK: SoundCloud (public web client: `client_id` + api-v2)

    /// Scripts of soundcloud.com; one of them declares the public `client_id`.
    static func soundCloudScripts(html: String) -> [URL] {
 html.matches(of: /src="(https:\/\/a-v2\.sndcdn\.com\/assets\/[^"]+\.js)"/).compactMap { URL(string: String($0.1)) }
    }

    static func soundCloudClientID(script: String) -> String? {
 script.firstMatch(of: /client_id:"([A-Za-z0-9]{32})"/).map { String($0.1) }
    }

    /// A playlist row: complete for the first few tracks, only an id after that.
    enum SoundCloudEntry: Equatable, Sendable {
        case track(ImportedTrack)
        case id(Int)
    }

    /// `/resolve` answer for a set.
    static func soundCloudPlaylist(_ data: Data) throws -> (name: String, entries: [SoundCloudEntry]) {
        let root = try JSONNode(data: data)
        guard root["kind"].string == "playlist" else { throw MusicSourceError.notFound }
        let entries: [SoundCloudEntry] = root["tracks"].array.compactMap { node in
     if let track = soundCloudTrack(node) { return .track(track) }
     return (node["id"].value as? Int).map(SoundCloudEntry.id)
        }
        return (root["title"].string ?? "SoundCloud", entries)
    }

    /// `/tracks?ids=…` answer, by id.
    static func soundCloudTracks(_ data: Data) throws -> [Int: ImportedTrack] {
        var result: [Int: ImportedTrack] = [:]
        for node in try JSONNode(data: data).array {
     if let id = node["id"].value as? Int, let track = soundCloudTrack(node) { result[id] = track }
        }
        return result
    }

    private static func soundCloudTrack(_ node: JSONNode) -> ImportedTrack? {
        guard let title = node["title"].string, !title.isEmpty else { return nil }
        let metadata = node["publisher_metadata"]
 let artist = metadata["artist"].string.flatMap { $0.isEmpty ? nil : $0 } ?? node["user"]["username"].string ?? ""
        let ms = node["duration"].value as? Double
        let isrc = metadata["isrc"].string.flatMap { $0.isEmpty ? nil : $0 }
 return ImportedTrack(title: title, artist: artist, duration: ms.map { $0 / 1000 }, isrc: isrc)
    }

    // MARK: CSV (Exportify, spreadsheets)

    /// Reads a CSV with a header line (`Track Name`, `Artist Name(s)`, `Duration (ms)`, `ISRC`…).
    /// Returns `nil` when the text is not such a CSV, so it is read as a plain list.
    static func csvList(_ text: String) -> [ImportedTrack]? {
        let rows = csvRows(text)
        guard rows.count >= 2, let header = rows.first, header.count >= 2 else { return nil }
        let names = header.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        func column(_ candidates: [String]) -> Int? { names.firstIndex { candidates.contains($0) } }
 guard let titleColumn = column(["track name", "title", "titre", "name", "nom", "song", "chanson"]) else { return nil }
        let artistColumn = column(["artist name(s)", "artist name", "artist", "artists", "artiste", "artistes"])
        let durationColumn = column(["duration (ms)", "duration", "durée", "duree", "length"])
        let isrcColumn = column(["isrc"])
 let durationInMs = durationColumn.map { names[$0].contains("ms") } ?? false

        return rows.dropFirst().compactMap { row in
     func value(_ index: Int?) -> String? {
  guard let index, row.indices.contains(index) else { return nil }
  let cell = row[index].trimmingCharacters(in: .whitespaces)
  return cell.isEmpty ? nil : cell
     }
     guard let title = value(titleColumn) else { return nil }
     let artist = (value(artistColumn) ?? "").replacingOccurrences(of: ";", with: ", ")
     return ImportedTrack(title: title, artist: artist,
     duration: value(durationColumn).flatMap { csvDuration($0, inMilliseconds: durationInMs) },
     isrc: value(isrcColumn))
        }
    }

    /// RFC 4180: `,` or `;` separators, quoted cells with `""` escapes and line breaks.
    static func csvRows(_ text: String) -> [[String]] {
        let firstLine = text.prefix { !$0.isNewline }
        let separator: Character = firstLine.filter { $0 == ";" }.count > firstLine.filter { $0 == "," }.count ? ";" : ","
        var rows: [[String]] = [], row: [String] = [], cell = ""
 var quoted = false
 var iterator = Array(text).makeIterator()
        var pending: Character? = nil
 while let char = pending ?? iterator.next() {
     pending = nil
     if quoted {
  if char == "\"" {
      if let next = iterator.next() {
   if next == "\"" { cell.append("\"") } else { quoted = false; pending = next }
      } else { quoted = false }
  } else { cell.append(char) }
     } else if char == "\"" && cell.isEmpty {
  quoted = true
     } else if char == separator {
  row.append(cell); cell = ""
     } else if char.isNewline {
  row.append(cell); cell = ""
  if row.contains(where: { !$0.isEmpty }) { rows.append(row) }
  row = []
     } else {
  cell.append(char)
     }
        }
        row.append(cell)
 if row.contains(where: { !$0.isEmpty }) { rows.append(row) }
 return rows
    }

    private static func csvDuration(_ text: String, inMilliseconds: Bool) -> TimeInterval? {
        if text.contains(":") {
     let parts = text.split(separator: ":").compactMap { Double($0) }
     guard !parts.isEmpty else { return nil }
     return parts.reduce(0) { $0 * 60 + $1 }
        }
 guard let value = Double(text.replacingOccurrences(of: ",", with: ".")) else { return nil }
 return inMilliseconds || value > 10_000 ? value / 1000 : value
    }

    // MARK: Text ("Artist - Title" per line)

    static func textList(_ text: String) -> [ImportedTrack] {
        if let csv = csvList(text) { return csv }
 return text.split(whereSeparator: \.isNewline).compactMap { raw in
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
