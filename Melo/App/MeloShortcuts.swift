import AppIntents
import Foundation

/// Siri and Shortcuts: liked tracks, a playlist, or a radio.
@MainActor
private enum IntentPlayback {
    static func environment() throws -> AppEnvironment {
        guard let environment = AppEnvironment.current else { throw MeloIntentError.nothingToPlay }
        return environment
    }

    /// iOS may suspend an app launched in the background before the sound starts: wait for it (8 s at most).
    static func waitForSound(_ environment: AppEnvironment) async {
        for _ in 0..<40 {
            guard environment.player.status == .loading else { return }
            try? await Task.sleep(for: .milliseconds(200))
        }
    }
}

enum MeloIntentError: Error, CustomLocalizedStringResourceConvertible {
    case nothingToPlay

    var localizedStringResource: LocalizedStringResource { "Il n'y a aucun titre à lire." }
}

struct PlayLikedTracksIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Lire les titres likés"
    static let description = IntentDescription("Lance tes titres likés en lecture aléatoire.")

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        let environment = try IntentPlayback.environment()
        let tracks = environment.library.favorites.map(\.track)
        guard !tracks.isEmpty else { throw MeloIntentError.nothingToPlay }
        environment.playerViewModel.shufflePlay(tracks)
        await IntentPlayback.waitForSound(environment)
        return .result()
    }
}

struct PlayPlaylistIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Lire une playlist"
    static let description = IntentDescription("Lance une playlist de ta bibliothèque.")

    @Parameter(title: "Playlist") var playlist: PlaylistEntity
    @Parameter(title: "Lecture aléatoire", default: false) var shuffled: Bool

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        let environment = try IntentPlayback.environment()
        guard let tracks = environment.library.playlist(withID: playlist.id)?.tracks, !tracks.isEmpty else {
            throw MeloIntentError.nothingToPlay
        }
        if shuffled {
            environment.playerViewModel.shufflePlay(tracks)
        } else {
            environment.playerViewModel.play(tracks)
        }
        await IntentPlayback.waitForSound(environment)
        return .result()
    }
}

struct StartRadioIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Lancer une radio"
    static let description = IntentDescription("Lance une radio à partir du titre en cours ou du dernier titre écouté.")

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        let environment = try IntentPlayback.environment()
        let current = environment.player.currentTrack
        guard let track = [current, environment.library.history.first?.track].compactMap({ $0 }).first(where: { !$0.isLocal }) else {
            throw MeloIntentError.nothingToPlay
        }
        environment.player.startRadio(from: track)
        environment.player.resume()
        await environment.player.waitForRadio()
        await IntentPlayback.waitForSound(environment)
        return .result()
    }
}

struct PlaylistEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Playlist"
    static let defaultQuery = PlaylistQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct PlaylistQuery: EntityStringQuery {
    @MainActor
    func entities(for identifiers: [UUID]) async throws -> [PlaylistEntity] {
        all().filter { identifiers.contains($0.id) }
    }

    @MainActor
    func entities(matching string: String) async throws -> [PlaylistEntity] {
        all().filter { $0.name.localizedStandardContains(string) }
    }

    @MainActor
    func suggestedEntities() async throws -> [PlaylistEntity] { all() }

    @MainActor
    private func all() -> [PlaylistEntity] {
        (AppEnvironment.current?.library.playlists ?? []).map { PlaylistEntity(id: $0.playlistID, name: $0.name) }
    }
}

struct MeloShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: PlayLikedTracksIntent(),
                    phrases: ["Lis mes titres likés dans \(.applicationName)", "Lance mes favoris dans \(.applicationName)"],
                    shortTitle: "Titres likés", systemImageName: "heart.fill")
        AppShortcut(intent: PlayPlaylistIntent(),
                    phrases: ["Lance \(\.$playlist) dans \(.applicationName)", "Lis une playlist dans \(.applicationName)"],
                    shortTitle: "Playlist", systemImageName: "music.note.list")
        AppShortcut(intent: StartRadioIntent(),
                    phrases: ["Lance une radio dans \(.applicationName)"],
                    shortTitle: "Radio", systemImageName: "dot.radiowaves.left.and.right")
    }
}
