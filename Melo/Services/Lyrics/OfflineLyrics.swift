import Foundation

/// Lyrics of the downloaded tracks, one small file per track.
actor OfflineLyrics {
    private struct Saved: Codable {
        struct Line: Codable {
            var time: TimeInterval
            var text: String
        }
        var synced: [Line]
        var plain: String?
        var isInstrumental: Bool
    }

    static let shared = OfflineLyrics()

    private let directory: URL
    private let service: LyricsService

    init(directory: URL = .applicationSupportDirectory.appending(path: "Lyrics"), service: LyricsService = LyricsService()) {
        self.directory = directory
        self.service = service
    }

    func lyrics(for trackID: String) -> Lyrics? {
        guard let data = try? Data(contentsOf: file(trackID)),
              let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return nil }
        let lyrics = Lyrics(synced: saved.synced.map { Lyrics.Line(time: $0.time, text: $0.text) },
                            plain: saved.plain, isInstrumental: saved.isInstrumental)
        return lyrics.isEmpty ? nil : lyrics
    }

    /// Gets the missing lyrics and deletes those of removed downloads.
    func sync(downloadedIDs: Set<String>, tracks: [Track]) async {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        for file in files where !downloadedIDs.contains(file.deletingPathExtension().lastPathComponent) {
            try? FileManager.default.removeItem(at: file)
        }
        for track in tracks where downloadedIDs.contains(track.id) {
            guard !Task.isCancelled else { return }
            guard !FileManager.default.fileExists(atPath: file(track.id).path) else { continue }
            do {
                // Empty lyrics are saved too, not to ask again at every launch.
                save(try await service.lyrics(for: track) ?? Lyrics(synced: [], plain: nil), for: track.id)
            } catch {
                return // no network: next time
            }
        }
    }

    func save(_ lyrics: Lyrics, for trackID: String) {
        let saved = Saved(synced: lyrics.synced.map { .init(time: $0.time, text: $0.text) },
                          plain: lyrics.plain, isInstrumental: lyrics.isInstrumental)
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: file(trackID), options: .atomic)
    }

    private func file(_ trackID: String) -> URL { directory.appending(path: "\(trackID).json") }
}
