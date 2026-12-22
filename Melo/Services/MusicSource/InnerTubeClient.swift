import Foundation

/// Minimal HTTP client for YouTube Music's internal API (InnerTube, `WEB_REMIX` client).
///
/// It only sends requests and returns raw JSON: parsing lives in `InnerTubeParser`
/// so that it can be unit-tested without network.
struct InnerTubeClient: Sendable {
    struct Configuration: Sendable {
 var baseURL = URL(string: "https://music.youtube.com/youtubei/v1/")!
        var clientName = "WEB_REMIX"
 /// Must look like a real web client version; bump it if YouTube starts rejecting it.
        var clientVersion = "1.20241211.01.00"
        var language = Configuration.preferredLanguage
        var region = Locale.current.region?.identifier ?? "FR"
        var userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
        var timeout: TimeInterval = 15

        /// The UI is French or English: results metadata follows the same language.
        static var preferredLanguage: String {
     Locale.current.language.languageCode?.identifier == "en" ? "en" : "fr"
        }
    }

    let configuration: Configuration
    let session: URLSession

    init(configuration: Configuration = Configuration(), session: URLSession = .shared) {
 self.configuration = configuration
        self.session = session
    }

    // MARK: - Endpoints

    func search(query: String, category: SearchCategory) async throws -> Data {
        try await post("search", body: RequestBody(query: query, params: Self.searchParams(for: category)))
    }

    func searchContinuation(token: String) async throws -> Data {
        try await post("search", body: RequestBody(), queryItems: [
     URLQueryItem(name: "ctoken", value: token),
     URLQueryItem(name: "continuation", value: token),
            URLQueryItem(name: "type", value: "next"),
        ])
    }

    func suggestions(input: String) async throws -> Data {
        try await post("music/get_search_suggestions", body: RequestBody(input: input))
    }

    func browse(id: String, params: String? = nil) async throws -> Data {
        try await post("browse", body: RequestBody(params: params, browseId: id))
    }

    /// "Up next" queue; with `playlistId = "RDAMVM" + videoId` it is the track's radio.
    func next(videoID: String, playlistID: String) async throws -> Data {
        try await post("next", body: RequestBody(videoId: videoID, playlistId: playlistID, isAudioOnly: true))
    }

    /// Filter parameters used by music.youtube.com for each search tab.
    static func searchParams(for category: SearchCategory) -> String? {
        switch category {
 case .all: nil
        case .songs: "EgWKAQIIAWoMEA4QChADEAQQCRAF"
        case .videos: "EgWKAQIQAWoMEA4QChADEAQQCRAF"
        case .albums: "EgWKAQIYAWoMEA4QChADEAQQCRAF"
        case .artists: "EgWKAQIgAWoMEA4QChADEAQQCRAF"
        case .playlists: "EgeKAQQoAEABagwQDhAKEAMQBBAJEAU="
        }
    }

    // MARK: - Transport

    private func post(_ endpoint: String, body: RequestBody, queryItems: [URLQueryItem] = []) async throws -> Data {
        var components = URLComponents(url: configuration.baseURL.appendingPathComponent(endpoint),
    resolvingAgainstBaseURL: false)!
 components.queryItems = [URLQueryItem(name: "prettyPrint", value: "false")] + queryItems

 var request = URLRequest(url: components.url!, timeoutInterval: configuration.timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("https://music.youtube.com", forHTTPHeaderField: "Origin")
        request.setValue(configuration.userAgent, forHTTPHeaderField: "User-Agent")

 var body = body
        body.context = .init(client: .init(clientName: configuration.clientName,
        clientVersion: configuration.clientVersion,
        hl: configuration.language,
 gl: configuration.region))
        request.httpBody = try JSONEncoder().encode(body)

 let data: Data
        let response: URLResponse
        do {
     (data, response) = try await session.data(for: request)
        } catch {
     throw MusicSourceError.from(error)
        }

        guard let http = response as? HTTPURLResponse else { throw MusicSourceError.decoding }
        switch http.statusCode {
        case 200..<300: return data
        case 404: throw MusicSourceError.notFound
        case 429: throw MusicSourceError.rateLimited
        default:
     throw MusicSourceError.innerTubeRejection(status: http.statusCode, body: data)
  ?? MusicSourceError.httpStatus(http.statusCode)
        }
    }

    func browseContinuation(token: String) async throws -> Data {
        try await post("browse", body: RequestBody(continuation: token))
    }

    /// JSON body. `nil` properties are omitted by the synthesized `Encodable`.
    private struct RequestBody: Encodable {
        struct Context: Encodable {
     struct Client: Encodable {
         let clientName: String
  let clientVersion: String
  let hl: String
         let gl: String
            }
     let client: Client
 }

        var context: Context?
        var query: String?
        var params: String?
        var input: String?
        var browseId: String?
 var continuation: String?
 var videoId: String?
        var playlistId: String?
 var isAudioOnly: Bool?
    }
}
