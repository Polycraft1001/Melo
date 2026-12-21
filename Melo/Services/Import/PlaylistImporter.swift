import Foundation
import Observation

/// Reads a playlist from YouTube, Spotify, Deezer or a text list, then matches each track
/// on YouTube Music. Nothing is saved until the user confirms the preview.
struct PlaylistImporter: Sendable {
    let source: any MusicSourceService
    var session: URLSession = .shared
    var userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"

    /// Deezer playlists can be long: stop after this many tracks.
    static let maxTracks = 500

    func read(_ input: ImportSource) async throws -> PlaylistImportParser.Parsed {
        switch input {
 case .youtubePlaylist(let id):
     let playlist = try await source.playlist(id: id)
     // YouTube tracks need no matching: they are already playable.
     let tracks = (playlist.tracks ?? []).map {
  ImportedTrack(title: $0.title, artist: $0.artistName, duration: $0.duration)
     }
     return .init(name: playlist.title, tracks: tracks)
        case .spotify(let kind, let id):
     let url = URL(string: "https://open.spotify.com/embed/\(kind)/\(id)")!
     let html = String(decoding: try await get(url), as: UTF8.self)
     return try PlaylistImportParser.spotifyEmbed(html: html)
        case .deezerPlaylist(let id):
     return try await readDeezer(id: id)
        case .deezerShortLink(let url):
     // deezer.page.link redirects to www.deezer.com/…/playlist/{id}.
     let (_, response) = try await send(URLRequest(url: url))
     guard let final = response.url, case .deezerPlaylist(let id) = ImportSource.detect(final.absoluteString) else {
  throw MusicSourceError.notFound
     }
     return try await readDeezer(id: id)
        case .text(let text):
     let tracks = PlaylistImportParser.textList(text)
     guard !tracks.isEmpty else { throw MusicSourceError.notFound }
     return .init(name: String(localized: "Playlist importée"), tracks: Array(tracks.prefix(Self.maxTracks)))
        }
    }

    /// YouTube playlists are already YouTube Music tracks.
    func youtubeTracks(id: String) async throws -> [Track] {
 try await source.playlist(id: id).tracks ?? []
    }

    /// Searches the track on YouTube Music and returns the best candidate.
    func match(_ wanted: ImportedTrack) async -> ImportMatch {
        do {
     let result = try await source.search(wanted.searchQuery, category: .songs)
     guard let best = TrackMatcher.best(result.tracks, for: wanted) else { return .init(wanted: wanted, track: nil, score: 0) }
     return .init(wanted: wanted, track: best.track, score: best.score)
        } catch {
     return .init(wanted: wanted, track: nil, score: 0, failed: true)
        }
    }

    // MARK: - Private

    private func readDeezer(id: String) async throws -> PlaylistImportParser.Parsed {
        let name = try PlaylistImportParser.deezerPlaylistName(try await get(URL(string: "https://api.deezer.com/playlist/\(id)")!))
        var tracks: [ImportedTrack] = []
        var next: URL? = URL(string: "https://api.deezer.com/playlist/\(id)/tracks?limit=100&index=0")
        while let url = next, tracks.count < Self.maxTracks {
     let page = try PlaylistImportParser.deezerTracksPage(try await get(url))
     tracks += page.tracks
     next = page.tracks.isEmpty ? nil : page.next
 }
        guard !tracks.isEmpty else { throw MusicSourceError.notFound }
 return .init(name: name, tracks: Array(tracks.prefix(Self.maxTracks)))
    }

    private func get(_ url: URL) async throws -> Data {
        try await send(URLRequest(url: url, timeoutInterval: 15)).0
    }

    private func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
 var request = request
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let (data, response): (Data, URLResponse)
 do { (data, response) = try await session.data(for: request) } catch { throw MusicSourceError.from(error) }
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
     throw http.statusCode == 404 ? MusicSourceError.notFound : MusicSourceError.httpStatus(http.statusCode)
 }
        return (data, response)
    }
}

/// Result of matching one imported track.
struct ImportMatch: Identifiable, Sendable {
    var id: UUID { wanted.id }
    let wanted: ImportedTrack
    var track: Track?
    var score: Double
    var failed = false
    /// The user can untick a match before saving.
    var isSelected = true

    enum Confidence { case good, unsure, none }
    var confidence: Confidence {
        guard track != nil else { return .none }
        return score >= 0.7 ? .good : .unsure
    }
}

/// Import screen state: paste → read → match (with progress) → preview → save.
@MainActor
@Observable
final class ImportViewModel {
    enum Phase: Equatable {
        case input
        case reading
        case matching(done: Int, total: Int)
 case preview
        case failed(String)
    }

    var input = ""
    var playlistName = ""
    private(set) var phase: Phase = .input
    private(set) var matches: [ImportMatch] = []
    private(set) var mayBeTruncated = false
    private(set) var detectedSource: ImportSource?

    @ObservationIgnored private let importer: PlaylistImporter
    @ObservationIgnored private let library: LibraryRepository
    @ObservationIgnored private var task: Task<Void, Never>?

    /// Searches run in parallel, a few at a time, to stay polite with YouTube.
    static let parallelSearches = 4

    init(source: any MusicSourceService, library: LibraryRepository) {
        importer = PlaylistImporter(source: source)
 self.library = library
    }

    var detectedSourceName: String? { ImportSource.detect(input)?.displayName }
    var selectedTracks: [Track] { matches.filter(\.isSelected).compactMap(\.track) }
    var foundCount: Int { matches.filter { $0.track != nil }.count }

    func start() {
 guard let source = ImportSource.detect(input) else { return }
        detectedSource = source
 task?.cancel()
        task = Task { await run(source) }
    }

    func cancel() {
        task?.cancel()
        phase = matches.isEmpty ? .input : .preview
    }

    func toggle(_ id: UUID) {
        guard let index = matches.firstIndex(where: { $0.id == id }) else { return }
        matches[index].isSelected.toggle()
    }

    func replace(_ id: UUID, with track: Track) {
        guard let index = matches.firstIndex(where: { $0.id == id }) else { return }
 matches[index].track = track
        matches[index].score = 1
        matches[index].isSelected = true
    }

    /// Saves the selected tracks as a new local playlist.
    @discardableResult
    func save() -> StoredPlaylist? {
 let tracks = selectedTracks
        guard !tracks.isEmpty else { return nil }
        let name = playlistName.trimmingCharacters(in: .whitespacesAndNewlines)
 return library.createPlaylist(named: name.isEmpty ? String(localized: "Playlist importée") : name, tracks: tracks)
    }

    func reset() {
        task?.cancel()
        input = ""; playlistName = ""; matches = []; mayBeTruncated = false; phase = .input
    }

    private func run(_ source: ImportSource) async {
        phase = .reading
        matches = []
        do {
     if case .youtubePlaylist(let id) = source {
  // Already YouTube tracks: no search needed.
  let playlist = try await importer.read(source)
  let tracks = try await importer.youtubeTracks(id: id)
  playlistName = playlist.name
  matches = tracks.map { ImportMatch(wanted: ImportedTrack(title: $0.title, artist: $0.artistName, duration: $0.duration),
  track: $0, score: 1) }
  phase = matches.isEmpty ? .failed(String(localized: "Cette playlist est vide ou privée.")) : .preview
  return
     }
     let parsed = try await importer.read(source)
     guard !Task.isCancelled else { return }
     playlistName = parsed.name
     mayBeTruncated = parsed.mayBeTruncated
     try await matchAll(parsed.tracks)
     phase = .preview
        } catch is CancellationError {
     return
 } catch {
     phase = .failed(Self.message(for: error, source: source))
 }
    }

    private func matchAll(_ tracks: [ImportedTrack]) async throws {
        phase = .matching(done: 0, total: tracks.count)
        var results = [ImportMatch?](repeating: nil, count: tracks.count)
        let importer = importer
        await withTaskGroup(of: (Int, ImportMatch).self) { group in
     var next = 0
     func addNext() {
  guard next < tracks.count else { return }
  let index = next, wanted = tracks[index]
  next += 1
  group.addTask { (index, await importer.match(wanted)) }
     }
     for _ in 0..<Self.parallelSearches { addNext() }
     var done = 0
     for await (index, match) in group {
  results[index] = match
  done += 1
  phase = .matching(done: done, total: tracks.count)
  // Show matches as they arrive, in the original order.
  matches = results.compactMap { $0 }
  if Task.isCancelled { group.cancelAll(); break }
  addNext()
     }
        }
 matches = results.compactMap { $0 }
        for index in matches.indices where matches[index].confidence == .none { matches[index].isSelected = false }
 try Task.checkCancellation()
    }

    static func message(for error: any Error, source: ImportSource) -> String {
        let mapped = MusicSourceError.from(error)
        switch (mapped, source) {
        case (.notFound, .spotify), (.decoding, .spotify):
     return String(localized: "Playlist Spotify introuvable. Vérifie qu'elle est publique (les mix personnels comme « Daily Mix » ne sont pas lisibles).")
        case (.notFound, .deezerPlaylist), (.notFound, .deezerShortLink):
     return String(localized: "Playlist Deezer introuvable. Vérifie qu'elle est publique.")
 case (.notFound, .text):
     return String(localized: "Aucun titre reconnu. Écris un titre par ligne, par exemple « Daft Punk - One More Time ».")
 default:
     return mapped.errorDescription ?? ""
        }
    }
}
