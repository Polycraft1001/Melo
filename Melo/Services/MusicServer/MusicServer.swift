import Foundation
import os

/// Catalogue of the user's own server. Every id it returns starts with `ServerID.prefix`.
protocol MusicServerClient: MusicSourceService {
    func newestAlbums() async throws -> [Album]
    func playlists() async throws -> [Playlist]
    /// Real address of a cover. It may contain the credentials: never store it.
    func coverURL(for coverID: String) -> URL?
}

extension MusicServerClient {
    func suggestions(for query: String) async throws -> [String] { [] }
    func releases(_ more: ArtistPage.More) async throws -> [SearchItem] { [] }
}

/// Ids of the server, told apart from YouTube ids, which never contain a dot.
enum ServerID {
    static let prefix = "server."

    static func isServer(_ id: String) -> Bool { id.hasPrefix(prefix) }
    static func wrap(_ id: String) -> String { prefix + id }
    static func unwrap(_ id: String) -> String { isServer(id) ? String(id.dropFirst(prefix.count)) : id }
}

/// Covers are stored as `melo-server://cover?id=…`: tracks are written in the history and in the
/// backups, which must never contain the credentials of the server.
enum ServerArtwork {
    private static let scheme = "melo-server"

    static func url(for coverID: String?) -> URL? {
        guard let coverID, !coverID.isEmpty else { return nil }
        var components = URLComponents()
        components.scheme = scheme
        components.host = "cover"
        components.queryItems = [URLQueryItem(name: "id", value: coverID)]
        return components.url
    }

    /// Address to download. Other URLs are returned unchanged; `nil` without a connected server.
    static func resolve(_ url: URL, account: ServerAccount? = ServerConnection.shared.account) -> URL? {
        guard url.scheme == scheme else { return url }
        guard let id = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first?.value else { return nil }
        return account?.client.coverURL(for: id)
    }
}

struct ServerAccount: Codable, Hashable, Sendable {
    enum Kind: String, Codable, CaseIterable, Identifiable, Sendable {
        case navidrome, jellyfin

        var id: String { rawValue }
        var name: String { self == .navidrome ? "Navidrome" : "Jellyfin" }
    }

    var kind: Kind
    var baseURL: URL
    var username: String
    /// Subsonic: MD5 of the password and the salt. Jellyfin: access token. Never the password.
    var secret: String
    var salt = ""
    /// Jellyfin only.
    var userID = ""
    var deviceID = ""

    var client: any MusicServerClient {
        switch kind {
        case .navidrome: SubsonicClient(account: self)
        case .jellyfin: JellyfinClient(account: self)
        }
    }
}

/// Account in use, readable from any thread. Written by `ServerStore`.
final class ServerConnection: Sendable {
    static let shared = ServerConnection()
    private let state: OSAllocatedUnfairLock<ServerAccount?>

    init(account: ServerAccount? = nil) {
        state = OSAllocatedUnfairLock(initialState: account)
    }

    var account: ServerAccount? {
        get { state.withLock { $0 } }
        set { state.withLock { $0 = newValue } }
    }
}

enum ServerAddress {
    /// "192.168.1.10:4533" → http, "musique.exemple.fr" → https. A typed scheme is kept.
    static func normalize(_ address: String) -> URL? {
        var text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        while text.hasSuffix("/") { text.removeLast() }
        guard !text.isEmpty else { return nil }
        let lowercased = text.lowercased()
        if !lowercased.hasPrefix("http://"), !lowercased.hasPrefix("https://") {
            let host = String(text.prefix { $0 != ":" && $0 != "/" })
            text = (isLocal(host) ? "http://" : "https://") + text
        }
        guard let url = URL(string: text), let host = url.host(), !host.isEmpty else { return nil }
        return url
    }

    static func isLocal(_ host: String) -> Bool {
        !host.contains(".") || host.lowercased().hasSuffix(".local") || host.allSatisfy { $0.isNumber || $0 == "." }
    }
}

/// Requests shared by both kinds of server.
struct ServerHTTP: Sendable {
    var session: URLSession = .shared

    static func url(_ base: URL, path: String, items: [URLQueryItem]) -> URL {
        let full = base.appending(path: path)
        guard var components = URLComponents(url: full, resolvingAgainstBaseURL: false) else { return full }
        components.queryItems = items
        // A plain "+" would be read as a space by the server.
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return components.url ?? full
    }

    func send(_ request: URLRequest) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw MusicSourceError.from(error)
        }
        switch (response as? HTTPURLResponse)?.statusCode ?? 0 {
        case 200..<300: return data
        case 404: throw MusicSourceError.notFound
        case 429: throw MusicSourceError.rateLimited
        case let status: throw MusicSourceError.httpStatus(status)
        }
    }
}

/// Sends the ids of the server to it, and leaves everything else to `base`.
struct ServerAwareMusicSource: MusicSourceService {
    let base: any MusicSourceService
    var connection = ServerConnection.shared

    private func source(for id: String) throws -> any MusicSourceService {
        guard ServerID.isServer(id) else { return base }
        guard let account = connection.account else { throw MusicSourceError.streamUnavailable(.unavailable) }
        return account.client
    }

    func album(id: String) async throws -> Album { try await source(for: id).album(id: id) }
    func artist(id: String) async throws -> ArtistPage { try await source(for: id).artist(id: id) }
    func playlist(id: String) async throws -> Playlist { try await source(for: id).playlist(id: id) }
    func radio(for trackID: String) async throws -> [Track] { try await source(for: trackID).radio(for: trackID) }
    func stream(for trackID: String, forceRefresh: Bool) async throws -> StreamInfo {
        try await source(for: trackID).stream(for: trackID, forceRefresh: forceRefresh)
    }

    /// Addresses of the server are known at once: nothing to prepare for them.
    func prefetch(_ trackIDs: [String]) async {
        let others = trackIDs.filter { !ServerID.isServer($0) }
        if !others.isEmpty { await base.prefetch(others) }
    }

    func search(_ query: String, category: SearchCategory) async throws -> SearchResult {
        try await base.search(query, category: category)
    }
    func loadMore(after previous: SearchResult) async throws -> SearchResult { try await base.loadMore(after: previous) }
    func suggestions(for query: String) async throws -> [String] { try await base.suggestions(for: query) }
    func releases(_ more: ArtistPage.More) async throws -> [SearchItem] { try await base.releases(more) }
    func warmUp() async { await base.warmUp() }
}
