import SwiftUI
import Observation

/// Persisted appearance preferences + the live color extracted from the current artwork.
@MainActor
@Observable
final class AppearanceSettings {
    var theme: AppTheme { didSet { store(theme.rawValue, .theme) } }
    var accent: AccentChoice { didSet { store(accent.rawValue, .accent) } }
    var playerBackground: PlayerBackgroundStyle { didSet { store(playerBackground.rawValue, .playerBackground) } }
    var artworkCorners: ArtworkCornerStyle { didSet { store(artworkCorners.rawValue, .artworkCorners) } }
    var listDensity: ListDensity { didSet { store(listDensity.rawValue, .listDensity) } }
    var miniPlayerStyle: MiniPlayerStyle { didSet { store(miniPlayerStyle.rawValue, .miniPlayerStyle) } }
    var hapticsEnabled: Bool { didSet { defaults.set(hapticsEnabled, forKey: Key.haptics.rawValue) } }

    /// Dominant color of the current track's artwork (not persisted).
    var artworkColor: Color?

    /// Accent actually applied to the UI.
    var resolvedAccent: Color {
 accent.color ?? artworkColor ?? AccentChoice.defaultColor
    }

    /// Base color of the full player background (always follows the artwork).
    var playerColor: Color {
        artworkColor ?? accent.color ?? AccentChoice.defaultColor
    }

    @ObservationIgnored private let defaults: UserDefaults

    private enum Key: String {
        case theme = "appearance.theme"
 case accent = "appearance.accent"
        case playerBackground = "appearance.playerBackground"
        case artworkCorners = "appearance.artworkCorners"
        case listDensity = "appearance.listDensity"
        case miniPlayerStyle = "appearance.miniPlayerStyle"
        case haptics = "appearance.haptics"
    }

    init(defaults: UserDefaults = .standard) {
 self.defaults = defaults
 theme = Self.load(defaults, .theme) ?? .system
 accent = Self.load(defaults, .accent) ?? .artwork
        playerBackground = Self.load(defaults, .playerBackground) ?? .artworkBlur
        artworkCorners = Self.load(defaults, .artworkCorners) ?? .rounded
 listDensity = Self.load(defaults, .listDensity) ?? .comfortable
        miniPlayerStyle = Self.load(defaults, .miniPlayerStyle) ?? .floating
        hapticsEnabled = defaults.object(forKey: Key.haptics.rawValue) as? Bool ?? true
    }

    func reset() {
        theme = .system
 accent = .artwork
        playerBackground = .artworkBlur
        artworkCorners = .rounded
        listDensity = .comfortable
        miniPlayerStyle = .floating
 hapticsEnabled = true
    }

    private func store(_ value: String, _ key: Key) {
        defaults.set(value, forKey: key.rawValue)
    }

    nonisolated private static func load<T: RawRepresentable>(_ defaults: UserDefaults, _ key: Key) -> T? where T.RawValue == String {
 defaults.string(forKey: key.rawValue).flatMap(T.init(rawValue:))
    }
}
