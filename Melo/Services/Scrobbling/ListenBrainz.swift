import Foundation
import Observation
import Security

/// One listening waiting to be sent.
struct PendingListen: Codable, Equatable, Sendable {
    var title: String
    var artist: String
    var album: String?
    var duration: TimeInterval?
    var listenedAt: Int

    /// `nil` when ListenBrainz would refuse it.
    init?(track: Track, startedAt: Date) {
        let title = track.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let artist = track.artistName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !track.isLive, !title.isEmpty, !artist.isEmpty else { return nil }
        self.title = title
        self.artist = artist
        album = track.albumTitle
        duration = track.duration
        listenedAt = Int(startedAt.timeIntervalSince1970)
    }
}

/// Requests to the API (https://listenbrainz.readthedocs.io).
struct ListenBrainzClient: Sendable {
    private static let base = URL(string: "https://api.listenbrainz.org/1")!
    /// Listens sent in one request.
    static let batchSize = 100

    var http = ServerHTTP()

    private struct Validation: Decodable {
        var valid: Bool?
        var user_name: String?
    }

    /// Name of the account, or `nil` when the token is refused.
    func userName(token: String) async throws -> String? {
        var request = URLRequest(url: Self.base.appending(path: "validate-token"))
        request.setValue("Token \(token)", forHTTPHeaderField: "Authorization")
        let data = try await http.send(request)
        guard let answer = try? JSONDecoder().decode(Validation.self, from: data) else { throw MusicSourceError.decoding }
        return answer.valid == true ? answer.user_name ?? "" : nil
    }

    func submit(_ listens: [PendingListen], token: String) async throws {
        var request = URLRequest(url: Self.base.appending(path: "submit-listens"))
        request.httpMethod = "POST"
        request.setValue("Token \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try Self.body(for: listens)
        _ = try await http.send(request)
    }

    static func body(for listens: [PendingListen]) throws -> Data {
        let payload = listens.map { listen -> [String: Any] in
            var info: [String: Any] = ["media_player": "Melo", "submission_client": "Melo"]
            if let duration = listen.duration { info["duration_ms"] = Int(duration * 1_000) }
            var metadata: [String: Any] = ["artist_name": listen.artist, "track_name": listen.title, "additional_info": info]
            if let album = listen.album, !album.isEmpty { metadata["release_name"] = album }
            return ["listened_at": listen.listenedAt, "track_metadata": metadata]
        }
        return try JSONSerialization.data(withJSONObject: ["listen_type": listens.count == 1 ? "single" : "import",
                                                           "payload": payload] as [String: Any])
    }
}

/// Account and listens not sent yet. Nothing is recorded without an account.
@MainActor
@Observable
final class ListenBrainzStore {
    static let shared = ListenBrainzStore()

    /// `nil` when not connected.
    private(set) var userName: String?
    private(set) var pending: [PendingListen] = []
    /// The token was revoked: it must be typed again.
    private(set) var isTokenRefused = false

    @ObservationIgnored private var token: String?
    @ObservationIgnored private var isSending = false
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let client: ListenBrainzClient
    private static let nameKey = "scrobbling.userName"
    private static let pendingKey = "scrobbling.pending"
    /// About a month without a connection.
    static let pendingLimit = 1_000

    init(defaults: UserDefaults = .standard, client: ListenBrainzClient = ListenBrainzClient()) {
        self.defaults = defaults
        self.client = client
        token = ScrobblingKeychain.load()
        userName = token == nil ? nil : defaults.string(forKey: Self.nameKey) ?? ""
        pending = defaults.data(forKey: Self.pendingKey)
            .flatMap { try? JSONDecoder().decode([PendingListen].self, from: $0) } ?? []
    }

    /// Returns `false` when ListenBrainz refuses the token.
    func connect(token typed: String) async throws -> Bool {
        let typed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty, let name = try await client.userName(token: typed) else { return false }
        ScrobblingKeychain.save(typed)
        token = typed
        userName = name
        isTokenRefused = false
        defaults.set(name, forKey: Self.nameKey)
        send()
        return true
    }

    func disconnect() {
        ScrobblingKeychain.delete()
        token = nil
        userName = nil
        isTokenRefused = false
        pending = []
        savePending()
        defaults.removeObject(forKey: Self.nameKey)
    }

    func record(_ track: Track, startedAt: Date) {
        guard token != nil, let listen = PendingListen(track: track, startedAt: startedAt) else { return }
        pending = Array((pending + [listen]).suffix(Self.pendingLimit))
        savePending()
        send()
    }

    /// What cannot be sent stays for the next listening.
    func send() {
        guard let token, !isSending, !isTokenRefused, !pending.isEmpty else { return }
        isSending = true
        Task {
            defer { isSending = false }
            while !pending.isEmpty, self.token == token {
                let batch = Array(pending.prefix(ListenBrainzClient.batchSize))
                do {
                    try await client.submit(batch, token: token)
                } catch MusicSourceError.httpStatus(401) {
                    isTokenRefused = true
                    return
                } catch MusicSourceError.httpStatus(400) {
                    // Refused for good: sending it again would block all the others.
                } catch {
                    return
                }
                // Disconnected meanwhile: the list is already empty.
                pending.removeAll { batch.contains($0) }
                savePending()
            }
        }
    }

    private func savePending() {
        defaults.set(try? JSONEncoder().encode(pending), forKey: Self.pendingKey)
    }
}

private enum ScrobblingKeychain {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "org.francestudent.melo.listenbrainz",
         kSecAttrAccount as String: "token"]
    }

    static func load() -> String? {
        var search = query
        search[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(search as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ token: String) {
        delete()
        var item = query
        item[kSecValueData as String] = Data(token.utf8)
        // Readable while the phone is locked, for background playback. Not copied to another device.
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    static func delete() {
        SecItemDelete(query as CFDictionary)
    }
}
