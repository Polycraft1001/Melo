import Foundation

/// Remembers "artist + title → YouTube Music track" for confident or hand-picked matches,
/// so re-importing (or syncing) a playlist needs no search for tracks already seen.
/// Stored as a small JSON file; at most `limit` entries, the oldest are dropped.
actor MatchCache {
    struct Entry: Codable, Sendable {
 var track: Track
        var score: Double
        var savedAt: Date
    }

    private let fileURL: URL?
    private let limit: Int
    private var entries: [String: Entry]

    /// `fileURL == nil`: memory only (tests, previews).
    init(fileURL: URL?, limit: Int = 20_000) {
        self.fileURL = fileURL
 self.limit = limit
 if let fileURL, let data = try? Data(contentsOf: fileURL),
    let decoded = try? JSONDecoder().decode([String: Entry].self, from: data) {
     entries = decoded
        } else {
     entries = [:]
        }
    }

    static let shared = MatchCache(fileURL: FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
 .appendingPathComponent("match-cache.json"))

    /// Key that ignores case, accents, "(feat. …)" and "- Remastered" noise.
    static func key(for wanted: ImportedTrack) -> String {
        "\(TrackMatcher.normalize(wanted.artist))|\(TrackMatcher.normalize(wanted.title))"
    }

    var count: Int { entries.count }

    func lookup(_ wanted: ImportedTrack) -> Entry? {
 entries[Self.key(for: wanted)]
    }

    func store(_ track: Track, score: Double, for wanted: ImportedTrack, at date: Date = .now) {
 entries[Self.key(for: wanted)] = Entry(track: track, score: score, savedAt: date)
 if entries.count > limit {
     let overflow = entries.count - limit
     for key in entries.sorted(by: { $0.value.savedAt < $1.value.savedAt }).prefix(overflow).map(\.key) {
  entries[key] = nil
     }
 }
    }

    func clear() {
        entries = [:]
 persist()
    }

    /// Written once per import (not per track).
    func persist() {
        guard let fileURL else { return }
        try? FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(entries) { try? data.write(to: fileURL, options: .atomic) }
    }
}
