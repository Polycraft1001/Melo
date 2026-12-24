import Foundation
import Observation
import Security

/// Connection to the user's server, kept in the keychain (never in the settings nor the backups).
@MainActor
@Observable
final class ServerStore {
    static let shared = ServerStore()

    private(set) var account: ServerAccount?
    /// False when the keychain refused the account: it is lost when the app closes.
    private(set) var isRemembered = true

    init() {
        account = ServerKeychain.load()
        ServerConnection.shared.account = account
    }

    /// Checks the credentials, then keeps the token. The password itself is never stored.
    func connect(kind: ServerAccount.Kind, address: String, username: String, password: String) async throws {
        guard let url = ServerAddress.normalize(address) else { throw MusicSourceError.notFound }
        let username = username.trimmingCharacters(in: .whitespaces)
        let new: ServerAccount
        switch kind {
        case .navidrome: new = try await SubsonicClient.login(baseURL: url, username: username, password: password)
        case .jellyfin: new = try await JellyfinClient.login(baseURL: url, username: username, password: password)
        }
        isRemembered = ServerKeychain.save(new)
        ServerConnection.shared.account = new
        account = new
    }

    func disconnect() {
        ServerKeychain.delete()
        ServerConnection.shared.account = nil
        account = nil
    }

    /// Messages of the login screen, more precise than the general ones.
    static func message(for error: any Error) -> String {
        switch MusicSourceError.from(error) {
        case .httpStatus(401), .httpStatus(403):
            String(localized: "Nom d'utilisateur ou mot de passe incorrect.")
        case .noConnection, .timeout:
            String(localized: "Serveur injoignable. Vérifie l'adresse et ta connexion.")
        case .notFound, .decoding:
            String(localized: "Aucun serveur de ce type à cette adresse.")
        case .unknown:
            String(localized: "Connexion impossible. Hors de ton réseau local, l'adresse doit commencer par https://.")
        case let other:
            other.errorDescription ?? ""
        }
    }
}

private enum ServerKeychain {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "org.francestudent.melo.server",
         kSecAttrAccount as String: "account"]
    }

    static func load() -> ServerAccount? {
        var search = query
        search[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(search as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(ServerAccount.self, from: data)
    }

    static func save(_ account: ServerAccount) -> Bool {
        guard let data = try? JSONEncoder().encode(account) else { return false }
        delete()
        var item = query
        item[kSecValueData as String] = data
        // Readable while the phone is locked, for background playback. Not copied to another device.
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    static func delete() {
        SecItemDelete(query as CFDictionary)
    }
}
