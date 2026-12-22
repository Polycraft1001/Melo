import SwiftUI
import Observation

/// Persisted appearance preferences + the live color extracted from the current artwork.
@MainActor
@Observable
final class AppearanceSettings {
    /// Complete visual theme. Use `apply(_:)` to change it.
    private(set) var skin: AppSkin {
        didSet {
     store(skin.rawValue, .skin)
            ThemeStore.shared.skin = skin
     Theme.applyNavigationBarFonts()
        }
    }
    /// Light/dark mode.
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
        case skin = "appearance.skin"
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
        // First launch with themes: colors and shapes chosen for the old design no longer apply.
        if defaults.string(forKey: Key.skin.rawValue) == nil {
     for key in [Key.accent, .artworkCorners, .playerBackground] { defaults.removeObject(forKey: key.rawValue) }
            defaults.set(AppSkin.vinyl.rawValue, forKey: Key.skin.rawValue)
        }
        let skin: AppSkin = Self.load(defaults, .skin) ?? .vinyl
        self.skin = skin
 theme = Self.load(defaults, .theme) ?? skin.preferredMode
 accent = Self.load(defaults, .accent) ?? .theme
        playerBackground = Self.load(defaults, .playerBackground) ?? .theme
        artworkCorners = Self.load(defaults, .artworkCorners) ?? .theme
 listDensity = Self.load(defaults, .listDensity) ?? .comfortable
        miniPlayerStyle = Self.load(defaults, .miniPlayerStyle) ?? .floating
        hapticsEnabled = defaults.object(forKey: Key.haptics.rawValue) as? Bool ?? true
        ThemeStore.shared.skin = skin
 Theme.applyNavigationBarFonts()
    }

    /// Switches theme, with the mode, accent and shapes it was designed for.
    func apply(_ skin: AppSkin) {
        self.skin = skin
        theme = skin.preferredMode
        accent = .theme
 playerBackground = .theme
 artworkCorners = .theme
        SharedTheme.save(skin.rawValue)
    }

    /// Default options of the current theme.
    func reset() {
        apply(skin)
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
