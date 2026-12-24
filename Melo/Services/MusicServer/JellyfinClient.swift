import Foundation

/// Music libraries of a Jellyfin server.
struct JellyfinClient: MusicServerClient {
    let account: ServerAccount
    var http = ServerHTTP()

    private static let pageSize = 40

    // MARK: - Requests

    private static func authorization(deviceID: String, token: String?) -> String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1"
        var header = "MediaBrowser Client=\"Melo\", Device=\"iPhone\", DeviceId=\"\(deviceID)\", Version=\"\(version)\""
        if let token { header += ", Token=\"\(token)\"" }
        return header
    }

    static func login(baseURL: URL, username: String, password: String) async throws -> ServerAccount {
        struct Answer: Decodable {
            struct User: Decodable {
                let id: String
                enum CodingKeys: String, CodingKey { case id = "Id" }
            }
            let user: User
            let token: String
            enum CodingKeys: String, CodingKey { case user = "User", token = "AccessToken" }
        }
        let deviceID = UUID().uuidString
        var request = URLRequest(url: baseURL.appending(path: "Users/AuthenticateByName"), timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(authorization(deviceID: deviceID, token: nil), forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(["Username": username, "Pw": password])
        let data = try await ServerHTTP().send(request)
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data) else { throw MusicSourceError.decoding }
        return ServerAccount(kind: .jellyfin, baseURL: baseURL, username: username, secret: answer.token,
                             userID: answer.user.id, deviceID: deviceID)
    }

    private func get<T: Decodable>(_ path: String, _ parameters: [String: String] = [:]) async throws -> T {
        let items = parameters.merging(["userId": account.userID]) { $1 }.sorted { $0.key < $1.key }
            .map { URLQueryItem(name: $0.key, value: $0.value) }
        var request = URLRequest(url: ServerHTTP.url(account.baseURL, path: path, items: items), timeoutInterval: 15)
        request.setValue(Self.authorization(deviceID: account.deviceID, token: account.secret), forHTTPHeaderField: "Authorization")
        let data = try await http.send(request)
        do { return try JSONDecoder().decode(T.self, from: data) } catch { throw MusicSourceError.decoding }
    }

    private func items(_ types: String, _ parameters: [String: String] = [:]) async throws -> Items {
        try await get("Items", ["includeItemTypes": types, "recursive": "true"].merging(parameters) { $1 })
    }

    // MARK: - Catalogue

    func search(_ query: String, category: SearchCategory) async throws -> SearchResult {
        guard category == .all else { return try await page(query, category: category, offset: 0) }
        async let artists = page(query, category: .artists, offset: 0, limit: 5)
        async let albums = page(query, category: .albums, offset: 0, limit: 10)
        async let songs = page(query, category: .songs, offset: 0)
        let items = try await artists.items + albums.items + songs.items
        return SearchResult(query: query, category: .all, items: items, continuation: nil)
    }

    func loadMore(after previous: SearchResult) async throws -> SearchResult {
        guard let offset = previous.continuation.flatMap({ Int($0) }) else {
            return .empty(query: previous.query, category: previous.category)
        }
        return try await page(previous.query, category: previous.category, offset: offset)
    }

    private func page(_ query: String, category: SearchCategory, offset: Int,
                      limit: Int = JellyfinClient.pageSize) async throws -> SearchResult {
        let parameters = ["searchTerm": query, "startIndex": String(offset), "limit": String(limit)]
        let found: Items
        switch category {
        case .songs: found = try await items("Audio", parameters)
        case .albums: found = try await items("MusicAlbum", parameters)
        case .playlists: found = try await items("Playlist", parameters)
        case .artists: found = try await get("Artists", parameters)
        case .all, .videos: return .empty(query: query, category: category)
        }
        let next = offset + found.items.count
        return SearchResult(query: query, category: category, items: found.items.map { $0.searchItem(for: category) },
                            continuation: !found.items.isEmpty && next < found.total ?? 0 ? String(next) : nil)
    }

    func newestAlbums() async throws -> [Album] {
        try await items("MusicAlbum", ["sortBy": "DateCreated", "sortOrder": "Descending", "limit": "30"]).items.map(\.album)
    }

    func playlists() async throws -> [Playlist] {
        try await items("Playlist", ["sortBy": "SortName"]).items.map(\.playlist)
    }

    func album(id: String) async throws -> Album {
        let id = ServerID.unwrap(id)
        let item: Item = try await get("Items/\(id)")
        var album = item.album
        album.tracks = try await items("Audio", ["parentId": id, "sortBy": "ParentIndexNumber,IndexNumber,SortName"]).items.map(\.track)
        return album
    }

    func playlist(id: String) async throws -> Playlist {
        let id = ServerID.unwrap(id)
        let item: Item = try await get("Items/\(id)")
        let content: Items = try await get("Playlists/\(id)/Items")
        var playlist = item.playlist
        // A playlist can also contain videos.
        let tracks = content.items.filter { $0.type == "Audio" }.map(\.track)
        playlist.tracks = tracks
        playlist.trackCount = tracks.count
        return playlist
    }

    func artist(id: String) async throws -> ArtistPage {
        let id = ServerID.unwrap(id)
        let item: Item = try await get("Items/\(id)")
        async let songs = items("Audio", ["artistIds": id, "sortBy": "PlayCount,SortName", "sortOrder": "Descending", "limit": "10"])
        async let albums = items("MusicAlbum", ["albumArtistIds": id, "sortBy": "ProductionYear,SortName", "sortOrder": "Descending"])
        let tracks = try await songs.items.map(\.track)
        let releases = try await albums.items.map { SearchItem.album($0.album) }
        return ArtistPage(artist: item.artist, about: item.overview.flatMap { $0.isEmpty ? nil : $0 }, topTracks: tracks,
                          sections: releases.isEmpty ? [] : [.init(title: String(localized: "Albums"), items: releases)])
    }

    // MARK: - Playback

    func stream(for trackID: String, forceRefresh: Bool) async throws -> StreamInfo {
        StreamInfo(trackID: trackID, url: streamURL(id: ServerID.unwrap(trackID)), expiresAt: .distantFuture)
    }

    /// The server sends the original file when AVPlayer can read it, and converts it to HLS otherwise.
    /// AVPlayer sends no custom header: the token has to be in the address.
    func streamURL(id: String) -> URL {
        ServerHTTP.url(account.baseURL, path: "Audio/\(id)/universal", items: [
            URLQueryItem(name: "ApiKey", value: account.secret),
            URLQueryItem(name: "UserId", value: account.userID),
            URLQueryItem(name: "DeviceId", value: account.deviceID),
            URLQueryItem(name: "Container", value: "mp3,aac,m4a|aac,m4a|alac,m4b|aac,flac,alac,wav"),
            URLQueryItem(name: "AudioCodec", value: "aac"),
            URLQueryItem(name: "TranscodingContainer", value: "ts"),
            URLQueryItem(name: "TranscodingProtocol", value: "hls"),
            URLQueryItem(name: "MaxStreamingBitrate", value: "140000000"),
        ])
    }

    func radio(for trackID: String) async throws -> [Track] {
        let id = ServerID.unwrap(trackID)
        let seed: Item = try await get("Items/\(id)")
        let mix: Items = try await get("Items/\(id)/InstantMix", ["limit": "50"])
        return [seed.track] + mix.items.filter { $0.id != id }.map(\.track)
    }

    func coverURL(for coverID: String) -> URL? {
        ServerHTTP.url(account.baseURL, path: "Items/\(coverID)/Images/Primary", items: [
            URLQueryItem(name: "maxWidth", value: "544"), URLQueryItem(name: "quality", value: "90"),
        ])
    }
}

// MARK: - Answers

extension JellyfinClient {
    struct Items: Decodable, Sendable {
        let items: [Item]
        let total: Int?
        enum CodingKeys: String, CodingKey { case items = "Items", total = "TotalRecordCount" }
    }

    struct Item: Decodable, Sendable {
        struct Reference: Decodable, Sendable {
            let id: String
            let name: String?
            enum CodingKeys: String, CodingKey { case id = "Id", name = "Name" }
        }

        let id: String
        let name: String?
        let type: String?
        let ticks: Double?
        let artists: [String]?
        let artistItems: [Reference]?
        let albumArtist: String?
        let albumArtists: [Reference]?
        let albumName: String?
        let albumID: String?
        let albumImage: String?
        let images: [String: String]?
        let year: Int?
        let childCount: Int?
        let overview: String?

        enum CodingKeys: String, CodingKey {
            case id = "Id", name = "Name", type = "Type", ticks = "RunTimeTicks", artists = "Artists"
            case artistItems = "ArtistItems", albumArtist = "AlbumArtist", albumArtists = "AlbumArtists"
            case albumName = "Album", albumID = "AlbumId", albumImage = "AlbumPrimaryImageTag", images = "ImageTags"
            case year = "ProductionYear", childCount = "ChildCount", overview = "Overview"
        }

        /// Own picture, or the one of the album.
        private var cover: URL? {
            if images?["Primary"] != nil { return ServerArtwork.url(for: id) }
            return albumImage == nil ? nil : ServerArtwork.url(for: albumID)
        }

        var track: Track {
            let names = (artists ?? []).joined(separator: ", ")
            return Track(id: ServerID.wrap(id), title: name ?? "", artistName: names.isEmpty ? albumArtist ?? "" : names,
                         artistID: (artistItems?.first ?? albumArtists?.first).map { ServerID.wrap($0.id) },
                         albumTitle: albumName, albumID: albumID.map(ServerID.wrap),
                         duration: ticks.map { $0 / 10_000_000 }, artworkURL: cover)
        }

        var album: Album {
            Album(id: ServerID.wrap(id), title: name ?? "", artistName: albumArtist ?? artists?.first ?? "",
                  artistID: albumArtists?.first.map { ServerID.wrap($0.id) }, year: year.map { String($0) }, artworkURL: cover)
        }

        var artist: Artist { Artist(id: ServerID.wrap(id), name: name ?? "", artworkURL: cover) }

        var playlist: Playlist {
            Playlist(id: ServerID.wrap(id), title: name ?? "", trackCount: childCount, artworkURL: cover)
        }

        func searchItem(for category: SearchCategory) -> SearchItem {
            switch category {
            case .albums: .album(album)
            case .artists: .artist(artist)
            case .playlists: .playlist(playlist)
            case .all, .songs, .videos: .track(track)
            }
        }
    }
}
