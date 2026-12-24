import Foundation

/// Requests to Radio Browser (https://www.radio-browser.info), a free directory run by volunteers.
struct RadioDirectory: Sendable {
    /// The servers come and go: the next one is tried when one does not answer.
    static let hosts = ["de1.api.radio-browser.info", "de2.api.radio-browser.info",
                        "fi1.api.radio-browser.info", "all.api.radio-browser.info"]
    static let pageSize = 60

    var http = ServerHTTP()

    static func searchItems(query: String, countryCode: String, tag: String?, offset: Int) -> [URLQueryItem] {
        var items = [
            URLQueryItem(name: "hidebroken", value: "true"),
            URLQueryItem(name: "is_https", value: "true"),
            URLQueryItem(name: "order", value: "clickcount"),
            URLQueryItem(name: "reverse", value: "true"),
            URLQueryItem(name: "limit", value: "\(pageSize)"),
            URLQueryItem(name: "offset", value: "\(offset)"),
        ]
        if !query.isEmpty { items.append(URLQueryItem(name: "name", value: query)) }
        if !countryCode.isEmpty { items.append(URLQueryItem(name: "countrycode", value: countryCode)) }
        if let tag { items.append(URLQueryItem(name: "tag", value: tag)) }
        return items
    }

    /// `hasMore` counts the answers before the ones iOS cannot play are removed.
    func search(query: String, countryCode: String, tag: String?,
                offset: Int = 0) async throws -> (stations: [RadioStation], hasMore: Bool) {
        let data = try await get("json/stations/search",
                                 Self.searchItems(query: query, countryCode: countryCode, tag: tag, offset: offset))
        let answers = try Self.decode(data)
        let stations = answers.compactMap(\.station)
        RadioRegistry.shared.remember(stations)
        return (stations, answers.count == Self.pageSize)
    }

    func station(id: String) async throws -> RadioStation {
        let answers = try Self.decode(try await get("json/stations/byuuid/\(id)", []))
        guard let station = answers.first?.station else { throw MusicSourceError.streamUnavailable(.unavailable) }
        RadioRegistry.shared.remember([station])
        return station
    }

    /// The directory ranks stations by plays and asks apps to report them.
    func countPlay(id: String) async { _ = try? await get("json/url/\(id)", []) }

    static func decode(_ data: Data) throws -> [RadioBrowserStation] {
        do {
            return try JSONDecoder().decode([RadioBrowserStation].self, from: data)
        } catch {
            throw MusicSourceError.decoding
        }
    }

    private func get(_ path: String, _ items: [URLQueryItem]) async throws -> Data {
        var lastError: any Error = MusicSourceError.noConnection
        for host in Self.hosts {
            guard let base = URL(string: "https://\(host)") else { continue }
            var request = URLRequest(url: ServerHTTP.url(base, path: path, items: items))
            request.timeoutInterval = 10
            request.setValue("Melo (github.com/Polycraft1001/Melo)", forHTTPHeaderField: "User-Agent")
            do {
                return try await http.send(request)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                lastError = error
            }
        }
        throw lastError
    }
}

/// Plays live stations, and leaves everything else to `base`.
struct RadioAwareMusicSource: MusicSourceService {
    let base: any MusicSourceService
    var directory = RadioDirectory()
    var registry = RadioRegistry.shared

    func stream(for trackID: String, forceRefresh: Bool) async throws -> StreamInfo {
        guard RadioID.isRadio(trackID) else { return try await base.stream(for: trackID, forceRefresh: forceRefresh) }
        let id = RadioID.unwrap(trackID)
        let station: RadioStation
        if !forceRefresh, let known = registry.station(id: id) {
            station = known
            Task(priority: .utility) { [directory] in await directory.countPlay(id: id) }
        } else {
            station = try await directory.station(id: id)
        }
        return StreamInfo(trackID: trackID, url: station.streamURL, expiresAt: .distantFuture)
    }

    func prefetch(_ trackIDs: [String]) async {
        let others = trackIDs.filter { !RadioID.isRadio($0) }
        if !others.isEmpty { await base.prefetch(others) }
    }

    func radio(for trackID: String) async throws -> [Track] {
        guard !RadioID.isRadio(trackID) else { throw MusicSourceError.notFound }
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
