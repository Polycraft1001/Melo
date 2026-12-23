import Foundation

/// Fast stream resolution through InnerTube's `player` endpoint with the `VISIONOS` client.
///
/// Why (measured in Dec. 2026, see docs/DEVELOPPEMENT.md, "Performance"):
/// - YouTubeKit downloads and runs YouTube's ~2 MB player JS for every track: ~8 s per track.
/// - The `VISIONOS` client needs no JS (yt-dlp lists it as `REQUIRE_JS_PLAYER: False`) and
///   answers in ~0.15 s with an `hlsManifestUrl`.
/// - Its progressive (`url`) formats only serve the first 1 MiB (HTTP 403 beyond), but its
///   **HLS** playlists are fully readable: ~5 s segments, playback after ~0.7 s, seek in ~0.1 s.
///
/// The player receives the audio-only HLS media playlist (AAC-LC preferred), not the master,
/// so no video segment is ever downloaded.
/// A `visitorData` value is required, otherwise YouTube answers `LOGIN_REQUIRED`.
struct InnerTubeStreamResolver: Sendable {
    struct Client: Sendable {
        var name = "VISIONOS"
 var version = "1.02"
        var numericID = "101"
        var deviceMake = "Apple"
        var deviceModel = "RealityDevice17,1"
        var osName = "visionOS"
        var osVersion = "26.5.23O471"
        var userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"
    }

    var client = Client()
    var session: URLSession = .shared
    var visitor: VisitorDataProvider = .shared
    var timeout: TimeInterval = 8

    static let playerURL = URL(string: "https://www.youtube.com/youtubei/v1/player?prettyPrint=false")!

    func resolve(trackID: String) async throws -> StreamInfo {
        do {
     return try await attempt(trackID: trackID, visitorData: try await visitor.value())
        } catch MusicSourceError.streamUnavailable(.extractionFailed) {
     // Stale or refused visitor data: retry once with a fresh one.
     return try await attempt(trackID: trackID, visitorData: try await visitor.refresh())
        }
    }

    private func attempt(trackID: String, visitorData: String) async throws -> StreamInfo {
        let response = try await post(playerBody(trackID: trackID, visitorData: visitorData), visitorData: visitorData)
 let player = try Self.parsePlayerResponse(response)
        let (masterData, _) = try await get(player.hlsManifestURL)
        guard let master = String(data: masterData, encoding: .utf8),
       let audioURL = Self.bestAudioPlaylist(inMaster: master, baseURL: player.hlsManifestURL) else {
     throw MusicSourceError.streamUnavailable(.noCompatibleFormat)
 }
        return StreamInfo(trackID: trackID, url: audioURL,
            expiresAt: Date.now.addingTimeInterval(player.expiresIn ?? StreamInfo.defaultLifetime),
     mimeType: "application/vnd.apple.mpegurl", loudnessDB: player.loudnessDB)
    }

    // MARK: - Network

    private func playerBody(trackID: String, visitorData: String) throws -> Data {
 let body: [String: Any] = [
            "videoId": trackID,
            "contentCheckOk": true,
     "racyCheckOk": true,
     "context": ["client": [
  "clientName": client.name, "clientVersion": client.version,
         "deviceMake": client.deviceMake, "deviceModel": client.deviceModel,
  "osName": client.osName, "osVersion": client.osVersion,
  "hl": InnerTubeClient.Configuration.preferredLanguage,
         "gl": Locale.current.region?.identifier ?? "FR",
         "visitorData": visitorData,
     ]],
        ]
        return try JSONSerialization.data(withJSONObject: body)
    }

    private func post(_ body: Data, visitorData: String) async throws -> Data {
        var request = URLRequest(url: Self.playerURL, timeoutInterval: timeout)
 request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(client.userAgent, forHTTPHeaderField: "User-Agent")
 request.setValue(client.numericID, forHTTPHeaderField: "X-YouTube-Client-Name")
 request.setValue(client.version, forHTTPHeaderField: "X-YouTube-Client-Version")
        request.setValue(visitorData, forHTTPHeaderField: "X-Goog-Visitor-Id")
 return try await send(request).0
    }

    private func get(_ url: URL) async throws -> (Data, URLResponse) {
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.setValue(client.userAgent, forHTTPHeaderField: "User-Agent")
 return try await send(request)
    }

    private func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
 let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
 } catch {
     throw MusicSourceError.from(error)
        }
 if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
     if http.statusCode == 429 { throw MusicSourceError.rateLimited }
     throw MusicSourceError.innerTubeRejection(status: http.statusCode, body: data)
  ?? MusicSourceError.httpStatus(http.statusCode)
 }
        return (data, response)
    }

    // MARK: - Parsing (pure, unit-tested)

    struct PlayerResponse: Equatable {
        let hlsManifestURL: URL
 let expiresIn: TimeInterval?
        /// `playerConfig.audioConfig.loudnessDb`: dB above YouTube's target (-14 LUFS).
        var loudnessDB: Double? = nil
    }

    /// dB above the target: `loudnessDb` when given, else absolute LKFS minus target LKFS (-14 by default).
    static func loudness(audioConfig: [String: Any]?) -> Double? {
        guard let config = audioConfig else { return nil }
        if let db = (config["loudnessDb"] as? NSNumber)?.doubleValue { return db }
        guard let absolute = (config["trackAbsoluteLoudnessLkfs"] as? NSNumber)?.doubleValue else { return nil }
 return absolute - ((config["loudnessTargetLkfs"] as? NSNumber)?.doubleValue ?? -14)
    }

    static func parsePlayerResponse(_ data: Data) throws -> PlayerResponse {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
     throw MusicSourceError.decoding
        }
 let playability = root["playabilityStatus"] as? [String: Any]
        let status = playability?["status"] as? String ?? "UNKNOWN"
 switch status {
        case "OK": break
        case "LOGIN_REQUIRED":
     let reason = (playability?["reason"] as? String ?? "").lowercased()
     if reason.contains("age") || reason.contains("âge") {
         throw MusicSourceError.streamUnavailable(.ageRestricted)
            }
     // Usually "confirm you're not a bot": the caller retries with fresh visitor data.
     throw MusicSourceError.streamUnavailable(.extractionFailed)
        case "UNPLAYABLE":
     throw MusicSourceError.streamUnavailable(.regionBlocked)
 case "ERROR":
     throw MusicSourceError.streamUnavailable(.unavailable)
        default:
     throw MusicSourceError.streamUnavailable(.extractionFailed)
        }
 let streaming = root["streamingData"] as? [String: Any]
        guard let hls = (streaming?["hlsManifestUrl"] as? String).flatMap(URL.init(string:)) else {
            if (root["videoDetails"] as? [String: Any])?["isLive"] as? Bool == true {
         throw MusicSourceError.streamUnavailable(.liveStream)
     }
     throw MusicSourceError.streamUnavailable(.noCompatibleFormat)
        }
        let expires = (streaming?["expiresInSeconds"] as? String).flatMap(TimeInterval.init)
     ?? streaming?["expiresInSeconds"] as? TimeInterval
 let loudness = Self.loudness(audioConfig: (root["playerConfig"] as? [String: Any])?["audioConfig"] as? [String: Any])
 return PlayerResponse(hlsManifestURL: hls, expiresIn: expires, loudnessDB: loudness)
    }

    /// Picks the audio rendition of an HLS master playlist.
    /// Prefers groups whose variants use AAC-LC (`mp4a.40.2`) over HE-AAC (`mp4a.40.5`).
    static func bestAudioPlaylist(inMaster master: String, baseURL: URL) -> URL? {
        var audioURIs: [String: String] = [:]   // group id -> URI
 var groupOrder: [String] = []
        var lcGroups: Set<String> = []

        for line in master.split(whereSeparator: \.isNewline).map(String.init) {
     if line.hasPrefix("#EXT-X-MEDIA:"), attribute("TYPE", in: line) == "AUDIO",
 let group = attribute("GROUP-ID", in: line), let uri = attribute("URI", in: line) {
  if audioURIs[group] == nil { groupOrder.append(group) }
         audioURIs[group] = uri
     } else if line.hasPrefix("#EXT-X-STREAM-INF:"),
 let group = attribute("AUDIO", in: line),
        attribute("CODECS", in: line)?.contains("mp4a.40.2") == true {
         lcGroups.insert(group)
            }
        }
 let group = groupOrder.first(where: lcGroups.contains) ?? groupOrder.first
 guard let group, let uri = audioURIs[group] else { return nil }
        return URL(string: uri, relativeTo: baseURL)?.absoluteURL
    }

    /// Reads `KEY=value` or `KEY="value"` from an HLS tag line.
    static func attribute(_ key: String, in line: String) -> String? {
        guard let range = line.range(of: "\(key)=") else { return nil }
 // Make sure we matched a whole key (preceded by ':' or ',').
        if range.lowerBound > line.startIndex {
            let previous = line[line.index(before: range.lowerBound)]
     if previous != ":" && previous != "," { return attribute(key, in: String(line[range.upperBound...])) }
        }
 let rest = line[range.upperBound...]
        if rest.first == "\"" {
     let value = rest.dropFirst()
     return value.firstIndex(of: "\"").map { String(value[..<$0]) }
        }
 return String(rest.prefix { $0 != "," })
    }
}

/// Anonymous `visitorData` required by InnerTube's player endpoint. Fetched once, then reused.
actor VisitorDataProvider {
    static let shared = VisitorDataProvider()

    private var cached: String?
    private var pending: Task<String, any Error>?
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func value() async throws -> String {
        if let cached { return cached }
        return try await refresh()
    }

    func refresh() async throws -> String {
        if let pending { return try await pending.value }
 let session = session
        let task = Task<String, any Error> {
     var request = URLRequest(url: URL(string: "https://www.youtube.com/youtubei/v1/visitor_id?prettyPrint=false")!,
  timeoutInterval: 8)
     request.httpMethod = "POST"
     request.setValue("application/json", forHTTPHeaderField: "Content-Type")
     request.httpBody = Data(#"{"context":{"client":{"clientName":"WEB","clientVersion":"2.20260101.00.00"}}}"#.utf8)
     let data: Data
     do { (data, _) = try await session.data(for: request) } catch { throw MusicSourceError.from(error) }
     guard let value = Self.parseVisitorData(data) else { throw MusicSourceError.decoding }
     return value
        }
        pending = task
        defer { pending = nil }
        let value = try await task.value
        cached = value
        return value
    }

    static func parseVisitorData(_ data: Data) -> String? {
 guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let value = root["responseContext"].flatMap({ $0 as? [String: Any] })?["visitorData"] as? String, !value.isEmpty {
     return value
 }
        return nil
    }
}
