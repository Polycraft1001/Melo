import Foundation

/// Converts raw InnerTube JSON into app models.
///
/// Pure functions only (no network, no state): this is the part most likely to break
/// when YouTube changes its responses, so it is covered by unit tests.
enum InnerTubeParser {

    // MARK: - Search

    static func searchResult(from data: Data, query: String, category: SearchCategory) throws -> SearchResult {
        let root = try JSONNode(data: data)
        guard root["contents"].exists || root["continuationContents"].exists else {
     throw MusicSourceError.decoding
        }

        var items: [SearchItem] = []
 // "Top result" card of the "all" tab (usually the artist).
        for card in root.findAll("musicCardShelfRenderer") {
     if let item = topResult(from: card) { items.append(item) }
 }
        items += root.findAll("musicResponsiveListItemRenderer").compactMap(item(from:))
        items = deduplicated(items).filter { matches($0, category) }

 let continuation = root.findFirst("nextContinuationData")["continuation"].string
        return SearchResult(query: query, category: category, items: items, continuation: continuation)
    }

    static func suggestions(from data: Data) throws -> [String] {
        let root = try JSONNode(data: data)
        let suggestions = root.findAll("searchSuggestionRenderer").compactMap { renderer -> String? in
     let text = renderer["suggestion"]["runs"].array.compactMap { $0["text"].string }.joined()
     return text.isEmpty ? nil : text
 }
        return Array(NSOrderedSet(array: suggestions)) as? [String] ?? suggestions
    }

    // MARK: - Album & playlist pages

    static func album(from data: Data, id: String) throws -> Album {
        let root = try JSONNode(data: data)
 let header = root.findFirst("musicResponsiveHeaderRenderer")
        guard header.exists else { throw MusicSourceError.decoding }

        let title = text(of: header["title"])
        let artistRuns = runs(of: header["straplineTextOne"])
 let artistName = artistRuns.map(\.text).joined()
        let artistID = artistRuns.first { $0.pageType == PageType.artist }?.browseID
        let year = groups(of: runs(of: header["subtitle"])).map(\.text).first(where: isYear)
        let artwork = artworkURL(header["thumbnail"])

 let tracks = root.findAll("musicResponsiveListItemRenderer").compactMap {
     trackRow(from: $0, fallbackArtist: artistName, fallbackArtistID: artistID,
       albumTitle: title, albumID: id, fallbackArtwork: artwork)
 }

 return Album(id: id, title: title, artistName: artistName, artistID: artistID,
       year: year, artworkURL: artwork, tracks: tracks)
    }

    static func playlist(from data: Data, id: String) throws -> Playlist {
        let root = try JSONNode(data: data)
        let header = root.findFirst("musicResponsiveHeaderRenderer")
        guard header.exists else { throw MusicSourceError.decoding }

        let author = text(of: header["straplineTextOne"])
        let artwork = artworkURL(header["thumbnail"])
        let tracks = root.findAll("musicResponsiveListItemRenderer").compactMap {
     trackRow(from: $0, fallbackArtist: nil, fallbackArtistID: nil,
       albumTitle: nil, albumID: nil, fallbackArtwork: nil)
        }
 let count = groups(of: runs(of: header["secondSubtitle"])).compactMap(trackCount(in:)).first

 return Playlist(id: id, title: text(of: header["title"]),
   author: author.isEmpty ? nil : author,
   trackCount: count ?? tracks.count, artworkURL: artwork, tracks: tracks)
    }

    // MARK: - Radio (`next` with playlistId "RDAMVM{videoId}")

    /// Tracks of a radio queue. The seed track comes first; rows without a video id are skipped.
    static func radio(from data: Data) throws -> [Track] {
        let root = try JSONNode(data: data)
 let rows = root.findAll("playlistPanelVideoRenderer")
        guard !rows.isEmpty else { throw MusicSourceError.decoding }
        var seen = Set<String>()
        return rows.compactMap { row -> Track? in
     guard let id = row["videoId"].string, seen.insert(id).inserted else { return nil }
     let title = text(of: row["title"])
     guard !title.isEmpty else { return nil }
     // "Artist et Other • 62 M de vues • 514 k J'aime" or "Artist • Album • 2013".
     let byline = groups(of: runs(of: row["longBylineText"]))
     let artistGroup = byline.first
     let albumGroup = byline.dropFirst().first { $0.hasPageType("MUSIC_PAGE_TYPE_ALBUM") }
     return Track(id: id, title: title,
     artistName: artistGroup?.text ?? "",
     artistID: artistGroup?.browseID(for: "MUSIC_PAGE_TYPE_ARTIST"),
     albumTitle: albumGroup?.text,
     albumID: albumGroup?.browseID(for: "MUSIC_PAGE_TYPE_ALBUM"),
     duration: clockDuration(text(of: row["lengthText"])),
     artworkURL: artworkURL(row))
        }
    }

    /// "4:07" or "1:02:03" → seconds.
    static func clockDuration(_ text: String) -> TimeInterval? {
 let parts = text.split(separator: ":").map { Double($0) }
 guard (2...3).contains(parts.count), parts.allSatisfy({ $0 != nil }) else { return nil }
 return parts.compactMap { $0 }.reduce(0) { $0 * 60 + $1 }
    }

    /// Token of the next page of a playlist (first page or continuation), `nil` on the last page.
    static func playlistContinuation(from data: Data) -> String? {
        guard let root = try? JSONNode(data: data) else { return nil }
        return root.findFirst("continuationCommand")["token"].string
     ?? root.findFirst("nextContinuationData")["continuation"].string
    }

    /// Tracks of a continuation page (`onResponseReceivedActions` or `continuationContents`).
    static func playlistContinuationTracks(from data: Data) throws -> [Track] {
        let root = try JSONNode(data: data)
 return root.findAll("musicResponsiveListItemRenderer").compactMap {
     trackRow(from: $0, fallbackArtist: nil, fallbackArtistID: nil,
albumTitle: nil, albumID: nil, fallbackArtwork: nil)
        }
    }

    // MARK: - Items

    /// One row of a search result.
    static func item(from renderer: JSONNode) -> SearchItem? {
 let columns = flexColumns(of: renderer)
 let title = columns.first?.map(\.text).joined() ?? ""
        guard !title.isEmpty else { return nil }

 let subtitle = droppingTypeLabel(groups(of: columns.count > 1 ? columns[1] : []))
 let artwork = artworkURL(renderer["thumbnail"])
        let browse = renderer["navigationEndpoint"]["browseEndpoint"]

        if let browseID = browse["browseId"].string {
     switch pageType(of: browse) {
     case PageType.artist:
         let detail = subtitle.map(\.text).joined(separator: " • ")
  return .artist(Artist(id: browseID, name: title, artworkURL: artwork,
          subtitle: detail.isEmpty ? nil : detail))
     case PageType.album:
  let artistGroup = subtitle.first { $0.hasPageType(PageType.artist) }
      ?? subtitle.first { !isYear($0.text) }
         return .album(Album(id: browseID, title: title,
 artistName: artistGroup?.text ?? "",
        artistID: artistGroup?.browseID(for: PageType.artist),
 year: subtitle.map(\.text).first(where: isYear),
        artworkURL: artwork))
     case PageType.playlist:
  return .playlist(Playlist(id: playlistID(fromBrowseID: browseID), title: title,
       author: subtitle.first?.text,
       trackCount: subtitle.compactMap(trackCount(in:)).first,
       artworkURL: artwork))
     default:
  return nil // podcasts, user profiles…
     }
 }

 guard let videoID = videoID(of: renderer), !isPodcast(renderer) else { return nil }
        let duration = subtitle.last.flatMap { parseDuration($0.text) }
        let albumGroup = subtitle.first { $0.hasPageType(PageType.album) }
        let artistGroup = subtitle.first { $0.hasPageType(PageType.artist) || $0.hasPageType(PageType.channel) }
     ?? subtitle.first { parseDuration($0.text) == nil && !$0.looksLikeStatistic }

 return .track(Track(id: videoID, title: title,
artistName: artistGroup?.text ?? artistFromAccessibility(renderer, title: title) ?? "",
artistID: artistGroup?.browseID(for: PageType.artist),
albumTitle: albumGroup?.text,
       albumID: albumGroup?.browseID(for: PageType.album),
duration: duration, artworkURL: artwork,
isExplicit: isExplicit(renderer)))
    }

    /// One row of an album or playlist page (duration is in a fixed column).
    private static func trackRow(from renderer: JSONNode, fallbackArtist: String?, fallbackArtistID: String?,
     albumTitle: String?, albumID: String?, fallbackArtwork: URL?) -> Track? {
 guard let videoID = videoID(of: renderer) else { return nil }
        let columns = flexColumns(of: renderer)
        let title = columns.first?.map(\.text).joined() ?? ""
        guard !title.isEmpty else { return nil }

 let subtitle = columns.count > 1 ? groups(of: columns[1]) : []
        let artistGroup = subtitle.first { $0.hasPageType(PageType.artist) || $0.hasPageType(PageType.channel) }
     ?? subtitle.first
 let albumGroup = (columns.count > 2 ? groups(of: columns[2]) : []).first { $0.hasPageType(PageType.album) }
        let fixed = renderer["fixedColumns"][0]["musicResponsiveListItemFixedColumnRenderer"]["text"]

        return Track(id: videoID, title: title,
       artistName: artistGroup?.text ?? fallbackArtist ?? "",
       artistID: artistGroup?.browseID(for: PageType.artist) ?? fallbackArtistID,
       albumTitle: albumGroup?.text ?? albumTitle,
       albumID: albumGroup?.browseID(for: PageType.album) ?? albumID,
       duration: parseDuration(text(of: fixed)),
       artworkURL: artworkURL(renderer["thumbnail"]) ?? fallbackArtwork,
       isExplicit: isExplicit(renderer))
    }

    private static func topResult(from card: JSONNode) -> SearchItem? {
 let titleRun = card["title"]["runs"][0]
        let browse = titleRun["navigationEndpoint"]["browseEndpoint"]
        guard pageType(of: browse) == PageType.artist,
       let id = browse["browseId"].string,
       let name = titleRun["text"].string else { return nil }
        let detail = droppingTypeLabel(groups(of: runs(of: card["subtitle"]))).map(\.text).joined(separator: " • ")
        return .artist(Artist(id: id, name: name, artworkURL: artworkURL(card["thumbnail"]),
         subtitle: detail.isEmpty ? nil : detail))
    }

    // MARK: - Runs

    enum PageType {
        static let artist = "MUSIC_PAGE_TYPE_ARTIST"
        static let album = "MUSIC_PAGE_TYPE_ALBUM"
 static let playlist = "MUSIC_PAGE_TYPE_PLAYLIST"
        static let channel = "MUSIC_PAGE_TYPE_USER_CHANNEL"
    }

    struct Run {
        let text: String
        let browseID: String?
        let pageType: String?
    }

    /// Runs between two " • " separators, e.g. ["Daft Punk"] or ["A", " & ", "B"].
    struct RunGroup {
        let runs: [Run]
        var text: String { runs.map(\.text).joined().trimmingCharacters(in: .whitespaces) }

        func hasPageType(_ type: String) -> Bool { runs.contains { $0.pageType == type } }
        func browseID(for type: String) -> String? { runs.first { $0.pageType == type }?.browseID }

        var looksLikeStatistic: Bool {
     let lowercased = text.lowercased()
     return InnerTubeParser.statisticKeywords.contains { lowercased.contains($0) }
 }
    }

    static let typeLabels: Set<String> = [
 "titre", "song", "vidéo", "video", "album", "single", "ep", "artiste", "artist",
        "playlist", "épisode", "episode", "profil", "profile", "podcast", "station",
    ]
    static let statisticKeywords = ["vues", "views", "lectures", "plays", "auditeurs", "listeners", "abonnés", "subscribers"]
    private static let trackCountKeywords = ["titre", "track", "song", "chanson", "morceau"]

    static func runs(of text: JSONNode) -> [Run] {
        text["runs"].array.compactMap { run in
     guard let value = run["text"].string else { return nil }
            let browse = run["navigationEndpoint"]["browseEndpoint"]
     return Run(text: value, browseID: browse["browseId"].string, pageType: pageType(of: browse))
        }
    }

    static func groups(of runs: [Run]) -> [RunGroup] {
 var groups: [RunGroup] = []
        var current: [Run] = []
 for run in runs {
     if run.text.trimmingCharacters(in: .whitespaces) == "•" {
         if !current.isEmpty { groups.append(RunGroup(runs: current)) }
  current = []
     } else {
         current.append(run)
     }
        }
        if !current.isEmpty { groups.append(RunGroup(runs: current)) }
        return groups.filter { !$0.text.isEmpty }
    }

    /// Removes a leading "Titre", "Album", "Artiste"… label (present in the "all" tab).
    static func droppingTypeLabel(_ groups: [RunGroup]) -> [RunGroup] {
        guard let first = groups.first,
       first.runs.allSatisfy({ $0.browseID == nil }),
       typeLabels.contains(first.text.lowercased()) else { return groups }
 return Array(groups.dropFirst())
    }

    private static func flexColumns(of renderer: JSONNode) -> [[Run]] {
        renderer["flexColumns"].array.map { runs(of: $0["musicResponsiveListItemFlexColumnRenderer"]["text"]) }
    }

    private static func text(of node: JSONNode) -> String {
        runs(of: node).map(\.text).joined()
    }

    private static func pageType(of browseEndpoint: JSONNode) -> String? {
        browseEndpoint["browseEndpointContextSupportedConfigs"]["browseEndpointContextMusicConfig"]["pageType"].string
    }

    // MARK: - Small helpers

    private static func videoID(of renderer: JSONNode) -> String? {
        renderer["playlistItemData"]["videoId"].string
     ?? renderer["overlay"].findFirst("watchEndpoint")["videoId"].string
    }

    private static func isPodcast(_ renderer: JSONNode) -> Bool {
 let type = renderer["overlay"].findFirst("musicVideoType").string ?? ""
        return type.contains("PODCAST")
    }

    private static func isExplicit(_ renderer: JSONNode) -> Bool {
        renderer["badges"].findAll("iconType").contains { $0.string == "MUSIC_EXPLICIT_BADGE" }
    }

    /// The play button label reads "Play <title> - <artist>" in every language.
    private static func artistFromAccessibility(_ renderer: JSONNode, title: String) -> String? {
        guard let label = renderer["overlay"].findFirst("accessibilityPlayData")["accessibilityData"]["label"].string,
let range = label.range(of: "\(title) - ", options: .backwards) else { return nil }
        let artist = String(label[range.upperBound...]).trimmingCharacters(in: .whitespaces)
 return artist.isEmpty ? nil : artist
    }

    /// Playlist browse ids are prefixed with "VL"; the playlist id itself is not.
    static func playlistID(fromBrowseID browseID: String) -> String {
        browseID.hasPrefix("VL") ? String(browseID.dropFirst(2)) : browseID
    }

    /// "5:38" → 338, "1:02:05" → 3725.
    static func parseDuration(_ text: String) -> TimeInterval? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: ":")
        guard (2...3).contains(parts.count) else { return nil }
        let numbers = parts.compactMap { Int($0) }
 guard numbers.count == parts.count else { return nil }
 return TimeInterval(numbers.reduce(0) { $0 * 60 + $1 })
    }

    private static func isYear(_ text: String) -> Bool {
 text.count == 4 && Int(text) != nil
    }

    private static func trackCount(in group: RunGroup) -> Int? {
 let lowercased = group.text.lowercased()
        guard trackCountKeywords.contains(where: { lowercased.contains($0) }) else { return nil }
        return Int(group.text.filter(\.isNumber))
    }

    /// Biggest thumbnail, upscaled to 544 px for Google user-content URLs.
    static func artworkURL(_ thumbnailContainer: JSONNode) -> URL? {
 guard let raw = thumbnailContainer.findFirst("thumbnails").array.last?["url"].string else { return nil }
 let resized = raw.replacingOccurrences(of: #"=w\d+-h\d+"#, with: "=w544-h544", options: .regularExpression)
        return URL(string: resized)
    }

    private static func deduplicated(_ items: [SearchItem]) -> [SearchItem] {
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }
    }

    private static func matches(_ item: SearchItem, _ category: SearchCategory) -> Bool {
        switch (category, item) {
        case (.all, _), (.songs, .track), (.videos, .track), (.artists, .artist),
      (.albums, .album), (.playlists, .playlist):
     true
 default:
     false
        }
    }
}

// MARK: - Artist pages

extension InnerTubeParser {
    static func artist(from data: Data, id: String) throws -> ArtistPage {
        let root = try JSONNode(data: data)
        let immersive = root["header"]["musicImmersiveHeaderRenderer"]
 let header = immersive.exists ? immersive : root["header"]["musicVisualHeaderRenderer"]
        let name = text(of: header["title"])
        guard header.exists, !name.isEmpty else { throw MusicSourceError.decoding }

        let listeners = text(of: header["monthlyListenerCount"])
        let about = text(of: header["description"])
        let artist = Artist(id: id, name: name, artworkURL: artworkURL(header["thumbnail"]),
subtitle: listeners.isEmpty ? nil : listeners)

        let shelf = root.findFirst("musicShelfRenderer")
        let topTracks = shelf["contents"].array.compactMap {
     trackRow(from: $0["musicResponsiveListItemRenderer"], fallbackArtist: name, fallbackArtistID: id,
albumTitle: nil, albumID: nil, fallbackArtwork: nil)
        }
        let allTracks = shelf["title"]["runs"][0]["navigationEndpoint"]["browseEndpoint"]["browseId"].string

        let sections = root.findAll("musicCarouselShelfRenderer").compactMap { carousel -> ArtistPage.Section? in
     let titleNode = carousel["header"]["musicCarouselShelfBasicHeaderRenderer"]["title"]
     let title = text(of: titleNode)
     let items = deduplicated(carousel["contents"].array.compactMap {
         cardItem(from: $0["musicTwoRowItemRenderer"], artistName: name, artistID: id)
     })
     guard !title.isEmpty, !items.isEmpty else { return nil }
     // Only the discography pages ("MPAD…") are plain grids of releases.
     let browse = titleNode["runs"][0]["navigationEndpoint"]["browseEndpoint"]
     let more = browse["browseId"].string.flatMap { browseID in
         browseID.hasPrefix("MPAD") ? ArtistPage.More(browseID: browseID, params: browse["params"].string) : nil
     }
            return ArtistPage.Section(title: title, items: items, more: more)
        }

        return ArtistPage(artist: artist, about: about.isEmpty ? nil : about, topTracks: topTracks,
     allTracksPlaylistID: allTracks.map { playlistID(fromBrowseID: $0) }, sections: sections)
    }

    /// Grid of all the albums or singles of an artist.
    static func releases(from data: Data) throws -> [SearchItem] {
        let root = try JSONNode(data: data)
 guard root["contents"].exists else { throw MusicSourceError.decoding }
        return deduplicated(root.findAll("musicTwoRowItemRenderer").compactMap {
     cardItem(from: $0, artistName: "", artistID: nil)
 })
    }

    /// Card of a shelf or grid: album, playlist, artist or video.
    private static func cardItem(from renderer: JSONNode, artistName: String, artistID: String?) -> SearchItem? {
 let title = text(of: renderer["title"])
        guard !title.isEmpty else { return nil }
        let artwork = artworkURL(renderer["thumbnailRenderer"])
 let subtitle = groups(of: runs(of: renderer["subtitle"]))
 let endpoint = renderer["navigationEndpoint"]

        if let videoID = endpoint["watchEndpoint"]["videoId"].string {
            let artistGroup = subtitle.first { $0.hasPageType(PageType.artist) }
     return .track(Track(id: videoID, title: title,
    artistName: artistGroup?.text ?? artistName,
    artistID: artistGroup?.browseID(for: PageType.artist) ?? artistID,
    artworkURL: artwork))
        }

        let browse = endpoint["browseEndpoint"]
 guard let browseID = browse["browseId"].string else { return nil }
 switch pageType(of: browse) {
        case PageType.album:
     return .album(Album(id: browseID, title: title, artistName: artistName, artistID: artistID,
    year: subtitle.map(\.text).first(where: isYear), artworkURL: artwork))
        case PageType.playlist:
     return .playlist(Playlist(id: playlistID(fromBrowseID: browseID), title: title,
          author: subtitle.first?.text, artworkURL: artwork))
        case PageType.artist:
     return .artist(Artist(id: browseID, name: title, artworkURL: artwork, subtitle: subtitle.first?.text))
        default:
     return nil
        }
    }
}
