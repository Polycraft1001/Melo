import ActivityKit
import AppIntents
import Foundation
import WidgetKit

/// Shared by the app and the widget extension: Live Activity model, intents and app-group store.

struct NowPlayingAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String
        var artist: String
        var isPlaying: Bool
        /// Date at which the track would have started if played without pause: the widget
        /// shows a live timer from it while playing (no update needed every second).
 var startedAt: Date
        var elapsed: Double
        var duration: Double?
        /// Set once the artwork is available in the app group (see `WidgetArtwork`).
        var artworkID: String? = nil
    }
}

/// Theme chosen in the app (`AppSkin` raw value), read by the widgets.
enum SharedTheme {
    private static let key = "widget.theme"

    static var current: String {
        UserDefaults(suiteName: WidgetTrack.appGroup)?.string(forKey: key) ?? "vinyl"
    }

    static func save(_ theme: String) {
        UserDefaults(suiteName: WidgetTrack.appGroup)?.set(theme, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// Last track shown by the home-screen widget, written by the app into the app group.
struct WidgetTrack: Codable, Hashable {
    var id: String
    var title: String
    var artist: String
    var isPlaying: Bool
    var updatedAt: Date
    /// Same meaning as in `NowPlayingAttributes.ContentState`.
    var startedAt: Date? = nil
    var elapsed: Double? = nil
    var duration: Double? = nil

    static let appGroup = "group.org.francestudent.melo"
    private static let key = "widget.track"

    static func load() -> WidgetTrack? {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: key) else { return nil }
 return try? JSONDecoder().decode(WidgetTrack.self, from: data)
    }

    func save() {
        guard let defaults = UserDefaults(suiteName: Self.appGroup), let data = try? JSONEncoder().encode(self) else { return }
        defaults.set(data, forKey: Self.key)
    }
}

/// Recently played tracks, most recent first.
struct WidgetRecent: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var artist: String

    static let limit = 6
    private static let key = "widget.recents"

    static func load() -> [WidgetRecent] {
 guard let data = UserDefaults(suiteName: WidgetTrack.appGroup)?.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([WidgetRecent].self, from: data)) ?? []
    }

    static func save(_ recents: [WidgetRecent]) {
 guard let data = try? JSONEncoder().encode(recents) else { return }
 UserDefaults(suiteName: WidgetTrack.appGroup)?.set(data, forKey: key)
    }

    /// Puts `recent` first, without duplicates, within the limit.
    static func adding(_ recent: WidgetRecent, to recents: [WidgetRecent]) -> [WidgetRecent] {
 Array(([recent] + recents.filter { $0.id != recent.id }).prefix(limit))
    }
}

/// Small square covers stored in the app group: widgets cannot download images while rendering.
enum WidgetArtwork {
    private static var directory: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: WidgetTrack.appGroup)?
     .appending(path: "WidgetArtwork", directoryHint: .isDirectory)
    }

    static func url(for id: String) -> URL? {
        directory?.appending(path: "\(id).jpg")
    }

    static func exists(_ id: String) -> Bool {
 url(for: id).map { FileManager.default.fileExists(atPath: $0.path) } ?? false
    }

    static func save(_ data: Data, id: String) -> Bool {
 guard let directory, let url = url(for: id) else { return false }
        do {
     try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
     // Readable while the phone is locked (Live Activity).
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
     return true
        } catch {
            return false
 }
    }

    /// Deletes the covers that no widget shows any more.
    static func prune(keeping ids: Set<String>) {
        guard let directory,
       let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else { return }
        for file in files where !ids.contains(file.deletingPathExtension().lastPathComponent) {
     try? FileManager.default.removeItem(at: file)
        }
    }
}

/// Commands sent by widget and Live Activity buttons. They run in the app process (LiveActivityIntent).
enum MeloCommand: Sendable {
    case togglePlayPause, next, previous
    case play(id: String)
}

@MainActor
enum MeloCommandBridge {
    /// Installed by the app at launch; `nil` in the widget process.
    static var handler: ((MeloCommand) -> Void)?
    static var isLoading: (() -> Bool)?

    /// Sends the command, then waits while the stream loads (8 s at most): iOS could otherwise
    /// suspend an app launched in the background before the sound starts.
    static func run(_ command: MeloCommand) async {
        handler?(command)
        for _ in 0..<40 {
     guard isLoading?() == true else { return }
     try? await Task.sleep(for: .milliseconds(200))
 }
    }
}

struct TogglePlayPauseIntent: AudioPlaybackIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Lecture / pause"
    init() {}
    func perform() async throws -> some IntentResult {
        await MeloCommandBridge.run(.togglePlayPause)
        return .result()
    }
}

struct NextTrackIntent: AudioPlaybackIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Titre suivant"
    init() {}
    func perform() async throws -> some IntentResult {
        await MeloCommandBridge.run(.next)
        return .result()
    }
}

struct PreviousTrackIntent: AudioPlaybackIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Titre précédent"
    init() {}
    func perform() async throws -> some IntentResult {
        await MeloCommandBridge.run(.previous)
 return .result()
    }
}

/// Plays a track of the history from a widget. Hidden from Shortcuts: it needs an internal id.
struct PlayTrackIntent: AudioPlaybackIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Lire un titre récent"
    static let isDiscoverable = false

    @Parameter(title: "Identifiant") var trackID: String

    init() {}
    init(trackID: String) { self.trackID = trackID }

    func perform() async throws -> some IntentResult {
        await MeloCommandBridge.run(.play(id: trackID))
        return .result()
    }
}
