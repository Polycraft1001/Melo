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

/// Commands sent by Live Activity buttons. They run in the app process (LiveActivityIntent).
enum MeloCommand: Sendable {
    case togglePlayPause, next
}

@MainActor
enum MeloCommandBridge {
    /// Installed by the app at launch; `nil` in the widget process.
    static var handler: ((MeloCommand) -> Void)?
}

struct TogglePlayPauseIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Lecture / pause"
    init() {}
    func perform() async throws -> some IntentResult {
        await MainActor.run { MeloCommandBridge.handler?(.togglePlayPause) }
 return .result()
    }
}

struct NextTrackIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Titre suivant"
    init() {}
    func perform() async throws -> some IntentResult {
        await MainActor.run { MeloCommandBridge.handler?(.next) }
        return .result()
    }
}
