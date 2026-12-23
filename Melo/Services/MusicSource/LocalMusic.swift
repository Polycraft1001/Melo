import AVFoundation
import Foundation
import Observation

/// Where the audio files imported by the user are kept. Usable from any thread.
enum LocalMusicFiles {
    static var directory: URL { .applicationSupportDirectory.appending(path: "LocalMusic", directoryHint: .isDirectory) }

    static func url(for trackID: String, in directory: URL = LocalMusicFiles.directory) -> URL? {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return files.first { $0.deletingPathExtension().lastPathComponent == trackID }
    }
}

/// Audio files (MP3, M4A, FLAC…) copied from the Files app.
@MainActor
@Observable
final class LocalMusicStore {
    static let shared = LocalMusicStore()

    private(set) var tracks: [Track] = []
    private(set) var isImporting = false
    @ObservationIgnored private let directory: URL
    private var index: URL { directory.appending(path: "index.json") }

    init(directory: URL = LocalMusicFiles.directory) {
        self.directory = directory
        if let data = try? Data(contentsOf: index), let saved = try? JSONDecoder().decode([Track].self, from: data) {
            tracks = saved
        }
    }

    /// Copies the files, so that they still play if the originals move. Returns how many could not be read.
    func importFiles(_ urls: [URL]) async -> Int {
        isImporting = true
        defer { isImporting = false }
        var failures = 0
        for url in urls {
            do {
                let track = try await Self.copy(url, to: directory)
                tracks.append(track)
                save()
            } catch {
                failures += 1
            }
        }
        tracks.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        save()
        return failures
    }

    func remove(_ track: Track) {
        if let url = LocalMusicFiles.url(for: track.id, in: directory) { try? FileManager.default.removeItem(at: url) }
        tracks.removeAll { $0.id == track.id }
        save()
    }

    private func save() {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? JSONEncoder().encode(tracks).write(to: index, options: .atomic)
    }

    /// Off the main thread: a FLAC file can be large.
    nonisolated private static func copy(_ url: URL, to directory: URL) async throws -> Track {
        // Files outside the app are only readable between these two calls.
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let id = Track.localPrefix + UUID().uuidString
        let file = directory.appending(path: "\(id).\(url.pathExtension)")
        try FileManager.default.copyItem(at: url, to: file)
        do {
            let asset = AVURLAsset(url: file)
            let (isPlayable, duration, metadata) = try await asset.load(.isPlayable, .duration, .commonMetadata)
            guard isPlayable else { throw MusicSourceError.streamUnavailable(.noCompatibleFormat) }
            func text(_ identifier: AVMetadataIdentifier) async -> String? {
                let item = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: identifier).first
                let value = (try? await item?.load(.stringValue)) ?? nil
                return value.flatMap { $0.isEmpty ? nil : $0 }
            }
            return Track(id: id,
                         title: await text(.commonIdentifierTitle) ?? url.deletingPathExtension().lastPathComponent,
                         artistName: await text(.commonIdentifierArtist) ?? "",
                         albumTitle: await text(.commonIdentifierAlbumName),
                         duration: duration.seconds.isFinite ? duration.seconds : nil)
        } catch {
            try? FileManager.default.removeItem(at: file)
            throw error
        }
    }
}

/// Plays the files of the user, and leaves everything else to `base`.
struct LocalAwareMusicSource: MusicSourceService {
    let base: any MusicSourceService
    var directory = LocalMusicFiles.directory

    private func isLocal(_ trackID: String) -> Bool { trackID.hasPrefix(Track.localPrefix) }

    func stream(for trackID: String, forceRefresh: Bool) async throws -> StreamInfo {
        guard isLocal(trackID) else { return try await base.stream(for: trackID, forceRefresh: forceRefresh) }
        guard let url = LocalMusicFiles.url(for: trackID, in: directory) else {
            throw MusicSourceError.streamUnavailable(.unavailable)
        }
        return StreamInfo(trackID: trackID, url: url, expiresAt: .distantFuture)
    }

    func prefetch(_ trackIDs: [String]) async {
        let remote = trackIDs.filter { !isLocal($0) }
        if !remote.isEmpty { await base.prefetch(remote) }
    }

    func radio(for trackID: String) async throws -> [Track] {
        guard !isLocal(trackID) else { throw MusicSourceError.notFound }
        return try await base.radio(for: trackID)
    }

    func search(_ query: String, category: SearchCategory) async throws -> SearchResult {
        try await base.search(query, category: category)
    }
    func loadMore(after previous: SearchResult) async throws -> SearchResult { try await base.loadMore(after: previous) }
    func suggestions(for query: String) async throws -> [String] { try await base.suggestions(for: query) }
    func album(id: String) async throws -> Album { try await base.album(id: id) }
    func artist(id: String) async throws -> ArtistPage { try await base.artist(id: id) }
    func releases(_ more: ArtistPage.More) async throws -> [SearchItem] { try await base.releases(more) }
    func playlist(id: String) async throws -> Playlist { try await base.playlist(id: id) }
    func warmUp() async { await base.warmUp() }
}
