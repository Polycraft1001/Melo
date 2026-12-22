import Foundation
import Observation

/// Reads a playlist from YouTube, Spotify, Deezer or a text list, then matches each track
/// on YouTube Music. Nothing is saved until the user confirms the preview.
struct PlaylistImporter: Sendable {
    let source: any MusicSourceService
    /// `nil` disables the cache.
    var cache: MatchCache?
    var session: URLSession = .shared
    var userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"

    /// Safety guard only (no functional limit): stops a runaway pagination.
    static let maxTracks = 10_000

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
     let embed = try PlaylistImportParser.spotifyEmbed(html: html)
     // The embed stops at 100 tracks: read the full playlist like the web player does.
     guard kind == "playlist", embed.mayBeTruncated,
    let token = PlaylistImportParser.spotifyEmbedToken(html: html),
    let full = try? await readSpotifyPathfinder(id: id, token: token),
    full.count > embed.tracks.count
     else { return embed }
     return .init(name: embed.name, tracks: full)
        case .deezerPlaylist(let id):
     return try await readDeezer(id: id)
        case .deezerShortLink(let url):
     // deezer.page.link redirects to www.deezer.com/…/playlist/{id}.
     let (_, response) = try await send(URLRequest(url: url))
     guard let final = response.url, case .deezerPlaylist(let id) = ImportSource.detect(final.absoluteString) else {
  throw MusicSourceError.notFound
     }
     return try await readDeezer(id: id)
        case .appleMusic(let url):
     let html = String(decoding: try await get(url), as: UTF8.self)
     let parsed = try PlaylistImportParser.appleMusicPage(html: html)
     return .init(name: parsed.name, tracks: Array(parsed.tracks.prefix(Self.maxTracks)), mayBeTruncated: parsed.mayBeTruncated)
 case .soundCloud(let url):
     return try await readSoundCloud(url: url)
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
    /// A confident or hand-picked earlier match is reused from the cache without searching.
    func match(_ wanted: ImportedTrack) async -> ImportMatch {
 if let cache, let hit = await cache.lookup(wanted) {
     return .init(wanted: wanted, track: hit.track, score: hit.score, fromCache: true)
 }
 let result = await searchMatch(wanted)
 if let cache, let track = result.track, result.confidence == .good {
     await cache.store(track, score: result.score, for: wanted)
 }
 return result
    }

    private func searchMatch(_ wanted: ImportedTrack) async -> ImportMatch {
 do {
     // The ISRC points to the exact recording when YouTube Music indexes it.
     if let isrc = wanted.isrc,
 let byCode = try? await source.search(isrc, category: .songs),
        let best = TrackMatcher.best(byCode.tracks, for: wanted), best.score >= 0.7 {
  return .init(wanted: wanted, track: best.track, score: best.score)
     }
     let result = try await source.search(wanted.searchQuery, category: .songs)
     guard let best = TrackMatcher.best(result.tracks, for: wanted) else { return .init(wanted: wanted, track: nil, score: 0) }
     return .init(wanted: wanted, track: best.track, score: best.score)
        } catch {
     return .init(wanted: wanted, track: nil, score: 0, failed: true)
        }
    }

    // MARK: - Private

    /// Candidates for a manual choice, sorted by matching score (ties keep YouTube's order).
    func candidates(for wanted: ImportedTrack, query: String) async throws -> [Track] {
 let text = query.trimmingCharacters(in: .whitespaces)
 let result = try await source.search(text.isEmpty ? wanted.searchQuery : text, category: .songs)
        return result.tracks.enumerated()
     .sorted { a, b in
  let (sa, sb) = (TrackMatcher.score(a.element, for: wanted), TrackMatcher.score(b.element, for: wanted))
  return sa != sb ? sa > sb : a.offset < b.offset
     }
     .map(\.element)
    }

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

    /// SoundCloud web client: `client_id` read from the site scripts, then api-v2 `/resolve`.
    /// The set gives full rows for the first tracks only; the others are fetched by ids (50 per call).
    private func readSoundCloud(url: URL) async throws -> PlaylistImportParser.Parsed {
        let home = String(decoding: try await get(URL(string: "https://soundcloud.com/")!), as: UTF8.self)
        var clientID: String?
        for script in PlaylistImportParser.soundCloudScripts(html: home).reversed() {
     if let id = PlaylistImportParser.soundCloudClientID(script: String(decoding: try await get(script), as: UTF8.self)) {
  clientID = id
  break
     }
        }
        guard let clientID else { throw MusicSourceError.decoding }

        var resolve = URLComponents(string: "https://api-v2.soundcloud.com/resolve")!
        resolve.queryItems = [.init(name: "url", value: url.absoluteString), .init(name: "client_id", value: clientID)]
 let (name, entries) = try PlaylistImportParser.soundCloudPlaylist(try await get(resolve.url!))

        let missing = entries.compactMap { if case .id(let id) = $0 { id } else { nil } }
        var fetched: [Int: ImportedTrack] = [:]
        for start in stride(from: 0, to: missing.count, by: 50) {
     let ids = missing[start..<min(start + 50, missing.count)].map(String.init).joined(separator: ",")
     var tracks = URLComponents(string: "https://api-v2.soundcloud.com/tracks")!
     tracks.queryItems = [.init(name: "ids", value: ids), .init(name: "client_id", value: clientID)]
     fetched.merge(try PlaylistImportParser.soundCloudTracks(try await get(tracks.url!))) { $1 }
 }
        let tracks: [ImportedTrack] = entries.compactMap {
     switch $0 {
     case .track(let track): track
     case .id(let id): fetched[id]
     }
        }
        guard !tracks.isEmpty else { throw MusicSourceError.notFound }
 return .init(name: name, tracks: Array(tracks.prefix(Self.maxTracks)))
    }

    private func get(_ url: URL) async throws -> Data {
        try await send(URLRequest(url: url, timeoutInterval: 15)).0
    }

    /// Spotify's internal GraphQL (`pathfinder/v1`, persisted `fetchPlaylist`), paginated by offset.
    /// Unofficial: the hash is read from the live web-player bundle so routine rotations keep working.
    /// Any failure returns to the caller, which falls back to the 100 embed tracks.
    private func readSpotifyPathfinder(id: String, token: String) async throws -> [ImportedTrack] {
        let home = String(decoding: try await get(URL(string: "https://open.spotify.com/")!), as: UTF8.self)
        guard let bundleURL = PlaylistImportParser.spotifyWebPlayerBundle(html: home) else { throw MusicSourceError.decoding }
 let bundle = String(decoding: try await get(bundleURL), as: UTF8.self)
        guard let hash = PlaylistImportParser.spotifyFetchPlaylistHash(bundle: bundle) else { throw MusicSourceError.decoding }

        let pageSize = 500
        var tracks: [ImportedTrack] = []
        var offset = 0
        while offset < Self.maxTracks {
     let variables = #"{"uri":"spotify:playlist:\#(id)","offset":\#(offset),"limit":\#(pageSize),"enableWatchFeedEntrypoint":false}"#
     let extensions = #"{"persistedQuery":{"version":1,"sha256Hash":"\#(hash)"}}"#
     var components = URLComponents(string: "https://api-partner.spotify.com/pathfinder/v1/query")!
     components.queryItems = [
  URLQueryItem(name: "operationName", value: "fetchPlaylist"),
  URLQueryItem(name: "variables", value: variables),
  URLQueryItem(name: "extensions", value: extensions),
     ]
     var request = URLRequest(url: components.url!, timeoutInterval: 20)
     request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
     request.setValue("WebPlayer", forHTTPHeaderField: "app-platform")
     request.setValue("application/json", forHTTPHeaderField: "Accept")
     let page = try PlaylistImportParser.spotifyPathfinderPage(try await send(request).0)
     tracks += page.tracks
     offset += page.itemCount
     if page.itemCount == 0 || offset >= page.totalCount { break }
        }
 return Array(tracks.prefix(Self.maxTracks))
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
    /// Reused from `MatchCache` (no search was made).
    var fromCache = false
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
    @ObservationIgnored private let cache: MatchCache?
    /// Called when matching ends; used to notify the user if the app went to the background.
    @ObservationIgnored var onMatchingFinished: ((_ name: String, _ found: Int, _ total: Int) -> Void)?
    @ObservationIgnored var onMatchingStarted: (() -> Void)?

    /// Searches run in parallel, a few at a time, to stay polite with YouTube.
    static let parallelSearches = 4

    init(source: any MusicSourceService, library: LibraryRepository, cache: MatchCache? = nil,
  syncing playlist: StoredPlaylist? = nil) {
 importer = PlaylistImporter(source: source, cache: cache)
 self.library = library
 self.cache = cache
 if let playlist, let link = playlist.sourceLink {
     input = link
     targetPlaylistID = playlist.playlistID
     isSyncing = true
 }
    }

    /// Opened from "Synchroniser": the link and the target playlist are fixed.
    private(set) var isSyncing = false
    var cachedCount: Int { matches.filter(\.fromCache).count }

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
 matches[index].failed = false
 matches[index].isSelected = true
 if let cache {
     let wanted = matches[index].wanted
     Task { await cache.store(track, score: 1, for: wanted); await cache.persist() }
 }
    }

    /// YouTube Music songs for a manual replacement, best candidates first.
    /// An empty `query` searches the original "artist title".
    func candidates(for id: UUID, query: String = "") async throws -> [Track] {
        guard let match = matches.first(where: { $0.id == id }) else { return [] }
        return try await importer.candidates(for: match.wanted, query: query)
    }

    /// `nil`: create a new playlist; otherwise add to this existing one (tracks already in it are skipped).
    var targetPlaylistID: UUID?
    var existingPlaylists: [StoredPlaylist] { library.playlists }
    private var targetPlaylist: StoredPlaylist? {
        targetPlaylistID.flatMap { id in library.playlists.first { $0.playlistID == id } }
    }
    /// Selected tracks that the target playlist does not contain yet.
    var newTrackCount: Int {
 guard let playlist = targetPlaylist else { return selectedTracks.count }
        var known = Set(playlist.entries.map(\.trackID))
 return selectedTracks.filter { known.insert($0.id).inserted }.count
    }

    /// Saves the selected tracks as a new local playlist, or adds the missing ones to the target playlist.
    @discardableResult
    func save() -> StoredPlaylist? {
 guard !selectedTracks.isEmpty else { return nil }
 let link = detectedSource.flatMap { $0.isLink ? input.trimmingCharacters(in: .whitespacesAndNewlines) : nil }
 if let playlist = targetPlaylist {
     library.addMissing(selectedTracks, to: playlist)
     if let link { library.setSourceLink(link, of: playlist) }
     return playlist
        }
 let created = createPlaylist()
 if let created, let link { library.setSourceLink(link, of: created) }
 return created
    }

    private func createPlaylist() -> StoredPlaylist? {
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
     onMatchingStarted?()
     try await matchAll(parsed.tracks)
     await cache?.persist()
     phase = .preview
     onMatchingFinished?(playlistName, foundCount, matches.count)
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
 case (.notFound, .appleMusic), (.decoding, .appleMusic):
     return String(localized: "Playlist Apple Music introuvable. Vérifie qu'elle est partagée publiquement.")
 case (.notFound, .soundCloud), (.decoding, .soundCloud):
     return String(localized: "Playlist SoundCloud introuvable. Vérifie qu'elle est publique.")
 case (.notFound, .text):
     return String(localized: "Aucun titre reconnu. Écris un titre par ligne, par exemple « Daft Punk - One More Time ».")
 default:
     return mapped.errorDescription ?? ""
        }
    }
}
