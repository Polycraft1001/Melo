import CryptoKit
import Foundation

/// Navidrome, and the other servers that speak the Subsonic API (1.16.1).
struct SubsonicClient: MusicServerClient {
    let account: ServerAccount
    var http = ServerHTTP()

    private static let pageSize = 40
    /// Formats AVPlayer reads as they are. The others are converted to MP3 by the server.
    static let playableFormats: Set<String> = ["mp3", "m4a", "m4b", "mp4", "aac", "alac", "flac", "wav", "aif", "aiff"]

    // MARK: - Requests

    static func token(password: String, salt: String) -> String {
        Insecure.MD5.hash(data: Data((password + salt).utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func login(baseURL: URL, username: String, password: String) async throws -> ServerAccount {
        let salt = String(UUID().uuidString.lowercased().filter { $0 != "-" }.prefix(16))
        let account = ServerAccount(kind: .navidrome, baseURL: baseURL, username: username,
                                    secret: token(password: password, salt: salt), salt: salt)
        _ = try await SubsonicClient(account: account).call("ping")
        return account
    }

    func url(_ method: String, _ parameters: [String: String] = [:]) -> URL {
        let identity = ["u": account.username, "t": account.secret, "s": account.salt,
                        "v": "1.16.1", "c": "Melo", "f": "json"]
        // Sorted: the same request always gives the same address.
        let items = identity.merging(parameters) { $1 }.sorted { $0.key < $1.key }
            .map { URLQueryItem(name: $0.key, value: $0.value) }
        return ServerHTTP.url(account.baseURL, path: "rest/\(method).view", items: items)
    }

    private func call(_ method: String, _ parameters: [String: String] = [:]) async throws -> Response {
        try Self.decode(try await http.send(URLRequest(url: url(method, parameters), timeoutInterval: 15)))
    }

    // MARK: - Catalogue

    func search(_ query: String, category: SearchCategory) async throws -> SearchResult {
        try await page(query, category: category, offset: 0)
    }

    func loadMore(after previous: SearchResult) async throws -> SearchResult {
        guard let offset = previous.continuation.flatMap({ Int($0) }) else {
            return .empty(query: previous.query, category: previous.category)
        }
        return try await page(previous.query, category: previous.category, offset: offset)
    }

    private func page(_ query: String, category: SearchCategory, offset: Int) async throws -> SearchResult {
        var counts = (artists: 0, albums: 0, songs: 0)
        switch category {
        case .all: counts = (5, 10, Self.pageSize)
        case .songs: counts.songs = Self.pageSize
        case .albums: counts.albums = Self.pageSize
        case .artists: counts.artists = Self.pageSize
        case .videos: return .empty(query: query, category: category)
        case .playlists:
            let items = try await playlists().filter { $0.title.localizedStandardContains(query) }.map(SearchItem.playlist)
            return SearchResult(query: query, category: category, items: items, continuation: nil)
        }
        let found = try await call("search3", [
            "query": query,
            "artistCount": String(counts.artists), "artistOffset": String(offset),
            "albumCount": String(counts.albums), "albumOffset": String(offset),
            "songCount": String(counts.songs), "songOffset": String(offset),
        ]).searchResult3
        let artists = (found?.artist ?? []).map { SearchItem.artist($0.model) }
        let albums = (found?.album ?? []).map { SearchItem.album($0.model) }
        let songs = (found?.song ?? []).map { SearchItem.track($0.model) }
        let items = artists + albums + songs
        let hasMore = category != .all && items.count >= Self.pageSize
        return SearchResult(query: query, category: category, items: items,
                            continuation: hasMore ? String(offset + Self.pageSize) : nil)
    }

    func newestAlbums() async throws -> [Album] {
        (try await call("getAlbumList2", ["type": "newest", "size": "30"]).albumList2?.album ?? []).map(\.model)
    }

    func playlists() async throws -> [Playlist] {
        (try await call("getPlaylists").playlists?.playlist ?? []).map(\.model)
    }

    func album(id: String) async throws -> Album {
        guard let album = try await call("getAlbum", ["id": ServerID.unwrap(id)]).album else { throw MusicSourceError.notFound }
        return album.model
    }

    func playlist(id: String) async throws -> Playlist {
        guard let playlist = try await call("getPlaylist", ["id": ServerID.unwrap(id)]).playlist else {
            throw MusicSourceError.notFound
        }
        return playlist.model
    }

    func artist(id: String) async throws -> ArtistPage {
        guard let artist = try await call("getArtist", ["id": ServerID.unwrap(id)]).artist else { throw MusicSourceError.notFound }
        // Popular tracks need Last.fm on the server: otherwise, any track of the artist.
        var songs = (try? await call("getTopSongs", ["artist": artist.name, "count": "10"]).topSongs?.song) ?? []
        if songs.isEmpty {
            let found = try? await call("search3", ["query": artist.name, "artistCount": "0", "albumCount": "0", "songCount": "50"])
            songs = Array((found?.searchResult3?.song ?? []).filter { $0.artistId == artist.id }.prefix(10))
        }
        let albums = (artist.album ?? []).sorted { ($0.year ?? 0) > ($1.year ?? 0) }.map { SearchItem.album($0.model) }
        return ArtistPage(artist: artist.model, topTracks: songs.map(\.model),
                          sections: albums.isEmpty ? [] : [.init(title: String(localized: "Albums"), items: albums)])
    }

    // MARK: - Playback

    func stream(for trackID: String, forceRefresh: Bool) async throws -> StreamInfo {
        let id = ServerID.unwrap(trackID)
        guard let song = try await call("getSong", ["id": id]).song else { throw MusicSourceError.notFound }
        return StreamInfo(trackID: trackID, url: streamURL(id: id, format: song.suffix), expiresAt: .distantFuture)
    }

    func streamURL(id: String, format: String?) -> URL {
        let isPlayable = Self.playableFormats.contains(format?.lowercased() ?? "")
        return url("stream", isPlayable
            ? ["id": id, "format": "raw"]
            : ["id": id, "format": "mp3", "estimateContentLength": "true"])
    }

    func radio(for trackID: String) async throws -> [Track] {
        let id = ServerID.unwrap(trackID)
        guard let seed = try await call("getSong", ["id": id]).song else { throw MusicSourceError.notFound }
        // Similar tracks need Last.fm on the server: otherwise, random ones.
        var songs = (try? await call("getSimilarSongs", ["id": id, "count": "50"]).similarSongs?.song) ?? []
        if songs.isEmpty { songs = try await call("getRandomSongs", ["size": "50"]).randomSongs?.song ?? [] }
        return [seed.model] + songs.filter { $0.id != id }.map(\.model)
    }

    func coverURL(for coverID: String) -> URL? { url("getCoverArt", ["id": coverID, "size": "544"]) }
}

// MARK: - Answers

extension SubsonicClient {
    static func decode(_ data: Data) throws -> Response {
        guard let response = try? JSONDecoder().decode(Envelope.self, from: data).response else { throw MusicSourceError.decoding }
        guard response.status == "ok" else {
            switch response.error?.code {
            case 40, 41, 44: throw MusicSourceError.httpStatus(401)
            case 50: throw MusicSourceError.httpStatus(403)
            case 70: throw MusicSourceError.notFound
            default: throw MusicSourceError.unknown(response.error?.message ?? "")
            }
        }
        return response
    }

    private struct Envelope: Decodable {
        let response: Response
        enum CodingKeys: String, CodingKey { case response = "subsonic-response" }
    }

    struct Response: Decodable, Sendable {
        struct Failure: Decodable, Sendable { let code: Int; let message: String? }
        struct Found: Decodable, Sendable { let artist: [ArtistItem]?; let album: [AlbumItem]?; let song: [Song]? }
        struct Albums: Decodable, Sendable { let album: [AlbumItem]? }
        struct Songs: Decodable, Sendable { let song: [Song]? }
        struct Playlists: Decodable, Sendable { let playlist: [PlaylistItem]? }

        let status: String
        let error: Failure?
        let searchResult3: Found?
        let albumList2: Albums?
        let playlists: Playlists?
        let album: AlbumItem?
        let artist: ArtistItem?
        let playlist: PlaylistItem?
        let song: Song?
        let topSongs: Songs?
        let similarSongs: Songs?
        let randomSongs: Songs?
    }

    struct Song: Decodable, Sendable {
        let id: String
        let title: String
        let artist: String?
        let artistId: String?
        let album: String?
        let albumId: String?
        let duration: Double?
        let coverArt: String?
        let suffix: String?

        var model: Track {
            Track(id: ServerID.wrap(id), title: title, artistName: artist ?? "", artistID: artistId.map(ServerID.wrap),
                  albumTitle: album, albumID: albumId.map(ServerID.wrap), duration: duration,
                  artworkURL: ServerArtwork.url(for: coverArt))
        }
    }

    struct AlbumItem: Decodable, Sendable {
        let id: String
        let name: String
        let artist: String?
        let artistId: String?
        let year: Int?
        let coverArt: String?
        let song: [Song]?

        var model: Album {
            Album(id: ServerID.wrap(id), title: name, artistName: artist ?? "", artistID: artistId.map(ServerID.wrap),
                  year: year.flatMap { $0 > 0 ? String($0) : nil }, artworkURL: ServerArtwork.url(for: coverArt),
                  tracks: song?.map(\.model))
        }
    }

    struct ArtistItem: Decodable, Sendable {
        let id: String
        let name: String
        let coverArt: String?
        let album: [AlbumItem]?

        var model: Artist { Artist(id: ServerID.wrap(id), name: name, artworkURL: ServerArtwork.url(for: coverArt)) }
    }

    struct PlaylistItem: Decodable, Sendable {
        let id: String
        let name: String
        let owner: String?
        let songCount: Int?
        let coverArt: String?
        let entry: [Song]?

        var model: Playlist {
            Playlist(id: ServerID.wrap(id), title: name, author: owner, trackCount: songCount,
                     artworkURL: ServerArtwork.url(for: coverArt), tracks: entry?.map(\.model))
        }
    }
}
