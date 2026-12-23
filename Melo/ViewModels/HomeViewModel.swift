import Foundation
import Observation

/// Home tab: greeting, "resume" card, shortcuts, shelves built from the user's own listening.
@MainActor
@Observable
final class HomeViewModel {
    /// Tiles of the 2-column shortcut grid at the top of Home.
    enum Shortcut: Identifiable {
 case favorites
        case playlist(StoredPlaylist)
 case track(Track)

 var id: String {
     switch self {
     case .favorites: "favorites"
     case .playlist(let playlist): "playlist:\(playlist.playlistID)"
     case .track(let track): "track:\(track.id)"
     }
 }
    }

    /// An artist the user listens to, with the artwork of one of their tracks.
    struct TopArtist: Identifiable, Hashable {
        let name: String
 let artworkURL: URL?
        let playCount: Int
        var id: String { name }
    }

    /// "Parce que tu écoutes X": fresh tracks of an artist the user likes.
    struct Discovery: Identifiable {
 let artist: String
 let tracks: [Track]
        var id: String { artist }
    }

    @ObservationIgnored private let library: LibraryRepository
    @ObservationIgnored private let source: (any MusicSourceService)?
    @ObservationIgnored private var loadedFor: [String] = []

    private(set) var discoveries: [Discovery] = []
    private(set) var isLoadingDiscoveries = false

    /// Similar tracks of one song the user likes, played as a whole.
    struct Mix: Identifiable {
        let artist: String
        let tracks: [Track]
        var id: String { artist }

 /// Other artists of the mix.
        var subtitle: String {
            var seen: Set<String> = [artist]
     return tracks.map { HomeViewModel.mainArtist($0.artistName) }
         .filter { !$0.isEmpty && seen.insert($0).inserted }
         .prefix(3).joined(separator: ", ")
 }

 var artworkURLs: [URL] {
     var seen = Set<URL>()
     return tracks.compactMap(\.artworkURL).filter { seen.insert($0).inserted }.prefix(4).map { $0 }
        }
    }

    private(set) var forYou: [Recommender.Suggestion] = []
    private(set) var mixes: [Mix] = []
    /// One track per artist the user does not know yet.
    private(set) var newArtists: [Track] = []
    private(set) var isLoadingRecommendations = false
    private(set) var recommendationsFailed = false
    @ObservationIgnored private var recommendedAt: Date?
    @ObservationIgnored private var recommendationRequest = 0
    /// The page must not change at every play: automatic refresh at most twice an hour.
    private static let recommendationLifetime: TimeInterval = 30 * 60

    init(library: LibraryRepository, source: (any MusicSourceService)? = nil) {
        self.library = library
 self.source = source
    }

    var greeting: LocalizedStringResource {
 switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: "Bonjour"
 case 12..<18: "Bon après-midi"
 default: "Bonsoir"
        }
    }

    /// Changes when it is worth checking the recommendations again.
    var recommendationTrigger: String {
        "\(lastTrack?.id ?? "")|\(library.favorites.isEmpty)|\(library.playlists.count)"
    }

    /// Reads the radio of the user's key tracks, then ranks the result (see `Recommender`).
    func loadRecommendations(force: Bool = false) async {
        guard let source else { return }
        if !force, !forYou.isEmpty, let recommendedAt,
           Date.now.timeIntervalSince(recommendedAt) < Self.recommendationLifetime { return }

        let plays = library.history.map { Recommender.Play(track: $0.track, date: $0.playedAt) }
        let favorites = library.favorites.map(\.track)
        let playlistTracks = library.playlists.flatMap(\.tracks)
 let seeds = Recommender.seeds(plays: plays, favorites: favorites, playlistTracks: playlistTracks)
        guard !seeds.isEmpty else {
     forYou = []; mixes = []; newArtists = []
            return
 }

 recommendationRequest += 1
 let request = recommendationRequest
        isLoadingRecommendations = true
        recommendationsFailed = false
 defer { if request == recommendationRequest { isLoadingRecommendations = false } }

        let found = await withTaskGroup(of: (Int, [Track]).self) { group in
     for (index, seed) in seeds.enumerated() {
         let id = seed.track.id
  group.addTask { (index, (try? await source.radio(for: id)) ?? []) }
     }
            var result: [Int: [Track]] = [:]
     for await (index, tracks) in group { result[index] = tracks }
     return result
        }
 guard !Task.isCancelled, request == recommendationRequest else { return }
        let radios = seeds.enumerated().compactMap { index, seed -> Recommender.Radio? in
     guard let tracks = found[index], !tracks.isEmpty else { return nil }
     return Recommender.Radio(seed: seed, tracks: tracks)
 }
        guard !radios.isEmpty else {
     // The previous recommendations stay on screen.
     recommendationsFailed = true
     return
        }

        // Large libraries: normalizing thousands of titles stays off the main thread.
 let known = plays.map(\.track) + favorites + playlistTracks
 let (suggestions, artists) = await Task.detached(priority: .userInitiated) {
            let suggestions = Recommender.rank(radios, known: known)
            return (suggestions, Recommender.newArtists(in: suggestions, known: known))
 }.value
        guard !Task.isCancelled, request == recommendationRequest else { return }
        forYou = suggestions
        newArtists = artists
        mixes = radios.map { radio in
     var seen: Set<String> = [radio.seed.track.id]
     let others = radio.tracks.filter { seen.insert($0.id).inserted }
     return Mix(artist: Self.mainArtist(radio.seed.track.artistName), tracks: [radio.seed.track] + others)
        }
 recommendedAt = .now
    }

    /// Last played track: shown as the big "Reprendre" card.
    var lastTrack: Track? { library.history.first?.track }

    /// Distinct tracks, most recent first.
    var recentTracks: [Track] {
        var seen = Set<String>()
        return library.history.map(\.track).filter { seen.insert($0.id).inserted }.prefix(12).map { $0 }
    }

    /// Most played tracks over the stored history.
    var topTracks: [Track] {
        let counts = Dictionary(grouping: library.history, by: \.trackID)
        return counts.values
     .filter { $0.count > 1 }
     .sorted { $0.count > $1.count }
     .prefix(8)
            .compactMap { $0.first?.track }
    }

    /// Artists ranked by plays (history) + likes, most listened first.
    var topArtists: [TopArtist] {
        var scores: [String: (count: Int, artwork: URL?)] = [:]
        let tracks = library.history.map(\.track) + library.favorites.map(\.track)
 for track in tracks {
     let name = Self.mainArtist(track.artistName)
     guard !name.isEmpty else { continue }
     let current = scores[name]
     scores[name] = ((current?.count ?? 0) + 1, current?.artwork ?? track.artworkURL)
 }
        return scores
     .map { TopArtist(name: $0.key, artworkURL: $0.value.artwork, playCount: $0.value.count) }
     .sorted { $0.playCount != $1.playCount ? $0.playCount > $1.playCount : $0.name < $1.name }
     .prefix(10)
     .map { $0 }
    }

    var favorites: [Track] { library.favorites.prefix(10).map(\.track) }
    var favoritesCount: Int { library.favorites.count }
    var playlists: [StoredPlaylist] { Array(library.playlists.prefix(8)) }

    /// Liked songs, then playlists, then recent tracks: up to 6 tiles (even count).
    var shortcuts: [Shortcut] {
 var items: [Shortcut] = []
 if !library.favorites.isEmpty { items.append(.favorites) }
        items += library.playlists.prefix(3).map(Shortcut.playlist)
        let free = 6 - items.count
        let last = lastTrack?.id
        items += recentTracks.filter { $0.id != last }.prefix(max(free, 0)).map(Shortcut.track)
        if items.count % 2 == 1, items.count > 1 { items.removeLast() }
 return items
    }

    var isEmpty: Bool { library.history.isEmpty && library.favorites.isEmpty && library.playlists.isEmpty }

    /// Still used by the Search tab when idle.
    var browseCategories: [BrowseCategory] { BrowseCategory.all }

    // MARK: - Discoveries

    /// Searches songs of the 2 most listened artists and keeps the ones never played.
    /// Does nothing if the top artists did not change since the last load.
    func loadDiscoveries(force: Bool = false) async {
        guard let source else { return }
        let artists = topArtists.prefix(2).map(\.name)
 guard !artists.isEmpty else { discoveries = []; return }
        guard force || artists != loadedFor else { return }
 loadedFor = artists
        isLoadingDiscoveries = true
        defer { isLoadingDiscoveries = false }

        let known = Set(library.history.map(\.trackID) + library.favorites.map(\.track.id))
        var result: [Discovery] = []
        await withTaskGroup(of: (Int, Discovery?).self) { group in
     for (index, artist) in artists.enumerated() {
  group.addTask {
      guard let page = try? await source.search(artist, category: .songs) else { return (index, nil) }
      let tracks = Self.discoveryTracks(page.tracks, artist: artist, known: known)
      return (index, tracks.count >= 3 ? Discovery(artist: artist, tracks: tracks) : nil)
         }
     }
            var ordered: [(Int, Discovery)] = []
     for await (index, discovery) in group {
  if let discovery { ordered.append((index, discovery)) }
     }
     result = ordered.sorted { $0.0 < $1.0 }.map(\.1)
        }
 discoveries = result
    }

    /// Tracks by that artist, not already heard, at most 10.
    nonisolated static func discoveryTracks(_ tracks: [Track], artist: String, known: Set<String>) -> [Track] {
        let wanted = TrackMatcher.normalize(artist)
        var seen = Set<String>()
        return tracks
     .filter { !known.contains($0.id) }
     .filter { TrackMatcher.normalize($0.artistName).contains(wanted) }
     .filter { seen.insert($0.id).inserted }
     .prefix(10)
     .map { $0 }
    }

    /// "Daft Punk, Pharrell Williams" → "Daft Punk"; "A & B" → "A"; "A feat. B" → "A".
    nonisolated static func mainArtist(_ name: String) -> String {
 var result = name
        for separator in [",", " & ", " et ", " feat. ", " feat ", " ft. ", " x ", " • "] {
     if let range = result.range(of: separator, options: .caseInsensitive) {
  result = String(result[..<range.lowerBound])
     }
 }
        return result.trimmingCharacters(in: .whitespaces)
    }
}
