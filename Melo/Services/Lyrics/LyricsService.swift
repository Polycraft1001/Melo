import Foundation

/// Lyrics of a track: time-synced when available, plain text otherwise.
struct Lyrics: Equatable, Sendable {
    struct Line: Equatable, Sendable {
        var time: TimeInterval
        var text: String
    }

    var synced: [Line]
    var plain: String?
    var isInstrumental = false

    var isEmpty: Bool { synced.isEmpty && (plain?.isEmpty ?? true) && !isInstrumental }

    /// Index of the line being sung at `time` (the last line that started), `nil` before the first one.
    func currentIndex(at time: TimeInterval) -> Int? {
        guard let first = synced.first, time >= first.time else { return nil }
        var low = 0, high = synced.count - 1
        while low < high {
            let mid = (low + high + 1) / 2
            if synced[mid].time <= time { low = mid } else { high = mid - 1 }
        }
        return low
    }

    /// Parses LRC: "[mm:ss.xx] text", several timestamps per line allowed, metadata tags ignored.
    static func parseLRC(_ lrc: String) -> [Line] {
        var lines: [Line] = []
        for raw in lrc.split(whereSeparator: \.isNewline) {
            var rest = Substring(raw)
            var times: [TimeInterval] = []
            while let match = rest.prefixMatch(of: /\[(\d{1,3}):(\d{1,2}(?:[.:]\d{1,3})?)\]\s*/) {
                let minutes = Double(match.1) ?? 0
                let seconds = Double(match.2.replacingOccurrences(of: ":", with: ".")) ?? 0
                times.append(minutes * 60 + seconds)
                rest = rest[match.range.upperBound...]
            }
            let text = rest.trimmingCharacters(in: .whitespaces)
            lines += times.map { Line(time: $0, text: text) }
        }
        return lines.sorted { $0.time < $1.time }
    }
}

/// LRCLIB (lrclib.net): free lyrics database, no key. Docs: https://lrclib.net/docs
struct LyricsService: Sendable {
    var session: URLSession = .shared
    var baseURL = URL(string: "https://lrclib.net/api/")!
    /// LRCLIB asks clients to identify themselves.
    var userAgent = "Melo/\(AppInfo.version) (https://github.com/toussaintrgn/Melo)"

    struct Record: Decodable, Sendable {
        var id: Int?
        var trackName: String?
        var artistName: String?
        var duration: Double?
        var instrumental: Bool?
        var plainLyrics: String?
        var syncedLyrics: String?

        var lyrics: Lyrics {
            Lyrics(synced: syncedLyrics.map(Lyrics.parseLRC) ?? [], plain: plainLyrics,
                   isInstrumental: instrumental ?? false)
        }
    }

    /// Exact signature first (title, artist, duration ±2 s), then a search scored like the importer.
    func lyrics(for track: Track) async throws -> Lyrics? {
        let artist = Self.mainArtist(track.artistName)
        let title = Self.cleanTitle(track.title)
        if let duration = track.duration {
            var items = [URLQueryItem(name: "track_name", value: title), URLQueryItem(name: "artist_name", value: artist),
                         URLQueryItem(name: "duration", value: String(Int(duration.rounded())))]
            if let album = track.albumTitle { items.append(URLQueryItem(name: "album_name", value: album)) }
            if let record: Record = try await get("get", items), !record.lyrics.isEmpty { return record.lyrics }
        }
        let results: [Record] = try await get("search", [URLQueryItem(name: "track_name", value: title),
                                                         URLQueryItem(name: "artist_name", value: artist)]) ?? []
        return Self.best(results, for: track)?.lyrics
    }

    /// Prefers synced lyrics, close duration and a matching title.
    static func best(_ records: [Record], for track: Track) -> Record? {
        let wanted = ImportedTrack(title: cleanTitle(track.title), artist: mainArtist(track.artistName), duration: track.duration)
        return records
            .filter { !$0.lyrics.isEmpty }
            .map { record -> (Record, Double) in
                let candidate = Track(id: "", title: record.trackName ?? "", artistName: record.artistName ?? "", duration: record.duration)
                var score = TrackMatcher.score(candidate, for: wanted)
                if record.syncedLyrics?.isEmpty == false { score += 0.05 }
                return (record, score)
            }
            .filter { $0.1 >= 0.6 }
            .max { $0.1 < $1.1 }?.0
    }

    /// "Artist, Other" / "Artist et Other" / "Artist feat. X" → "Artist".
    static func mainArtist(_ name: String) -> String {
        HomeViewModel.mainArtist(name)
    }

    /// Drops "(Official Video)", "[Clip officiel]", "(Lyrics)"…, which LRCLIB does not have.
    static func cleanTitle(_ title: String) -> String {
        title.replacing(/\s*[\(\[][^\)\]]*(official|officiel|clip|video|vidéo|lyrics|paroles|audio|visualizer|hd|4k)[^\)\]]*[\)\]]/.ignoresCase(), with: "")
            .trimmingCharacters(in: .whitespaces)
    }

    /// `nil` on 404 (no lyrics).
    private func get<T: Decodable>(_ path: String, _ items: [URLQueryItem]) async throws -> T? {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        components.queryItems = items
        var request = URLRequest(url: components.url!, timeoutInterval: 10)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw MusicSourceError.from(error)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 404 { return nil }
        guard (200..<300).contains(status) else { throw MusicSourceError.httpStatus(status) }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
