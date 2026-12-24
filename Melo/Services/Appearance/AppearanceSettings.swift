import SwiftUI
import Observation

/// Persisted appearance preferences + the live color extracted from the current artwork.
@MainActor
@Observable
final class AppearanceSettings {
    /// Original theme, or the one the custom theme comes from. Use `apply(_:)` to change it.
    private(set) var skin: AppSkin {
        didSet {
            store(skin.rawValue, .skin)
            ThemeStore.shared.skin = skin
            Theme.applyNavigationBarFonts()
        }
    }
    /// Custom or signature theme in use, `nil` with an original one.
    private(set) var customTheme: CustomTheme? {
        didSet {
            defaults.set(customTheme?.id.uuidString, forKey: Key.customThemeID.rawValue)
            CustomLookStore.shared.look = customTheme.map(ThemeLook.init)
            Theme.applyNavigationBarFonts()
        }
    }
    /// Themes made or received by the user.
    private(set) var customThemes: [CustomTheme] {
        didSet { defaults.set(try? JSONEncoder().encode(customThemes), forKey: Key.customThemes.rawValue) }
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

    /// Changes with every visible change of theme, not while a draft is being edited.
    struct Identity: Hashable {
        let skin: AppSkin
        let custom: CustomTheme?
    }

    var identity: Identity { Identity(skin: skin, custom: customTheme) }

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
        case customThemeID = "appearance.customThemeID"
        case customThemes = "appearance.customThemes"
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
        let saved = defaults.data(forKey: Key.customThemes.rawValue)
            .flatMap { try? JSONDecoder().decode([CustomTheme].self, from: $0) } ?? []
        let activeID = defaults.string(forKey: Key.customThemeID.rawValue)
        // Signature themes are part of the app: they are not in the saved list.
        let active = activeID.flatMap { id in (saved + SignatureThemes.all).first { $0.id.uuidString == id } }
        self.skin = skin
        customThemes = saved
        customTheme = active
        theme = Self.load(defaults, .theme) ?? skin.preferredMode
        accent = Self.load(defaults, .accent) ?? .theme
        playerBackground = Self.load(defaults, .playerBackground) ?? .theme
        artworkCorners = Self.load(defaults, .artworkCorners) ?? .theme
        listDensity = Self.load(defaults, .listDensity) ?? .comfortable
        miniPlayerStyle = Self.load(defaults, .miniPlayerStyle) ?? .floating
        hapticsEnabled = defaults.object(forKey: Key.haptics.rawValue) as? Bool ?? true
        ThemeStore.shared.skin = skin
        CustomLookStore.shared.look = active.map(ThemeLook.init)
        Theme.applyNavigationBarFonts()
        // Previews and tests must not change the real widgets.
        if defaults === UserDefaults.standard { SharedCustomTheme.save(active?.widgetColors) }
    }

    /// Switches to an original theme, with the mode, accent and shapes it was designed for.
    func apply(_ skin: AppSkin) {
        if customTheme != nil || self.skin != skin { ThemeReveal.play() }
        customTheme = nil
        self.skin = skin
        resetOverrides(mode: skin.preferredMode)
        SharedCustomTheme.save(nil)
        SharedTheme.save(skin.rawValue)
    }

    /// Switches to a custom theme, added to the list if it is new, or to a signature theme, never added.
    func apply(_ custom: CustomTheme) {
        if customTheme != custom { ThemeReveal.play() }
        if !SignatureThemes.contains(custom) { save(custom) }
        skin = custom.base
        customTheme = custom
        resetOverrides(mode: custom.mode)
        SharedCustomTheme.save(custom.widgetColors)
        SharedTheme.save(custom.base.rawValue)
    }

    private func resetOverrides(mode: AppTheme) {
        theme = mode
        accent = .theme
        playerBackground = .theme
        artworkCorners = .theme
    }

    // MARK: - Custom themes

    /// Adds the theme, or replaces the one with the same identifier.
    func save(_ custom: CustomTheme) {
        if let index = customThemes.firstIndex(where: { $0.id == custom.id }) {
            customThemes[index] = custom
        } else {
            customThemes.append(custom)
        }
    }

    /// Deleting the theme in use goes back to the original one it came from.
    func delete(_ custom: CustomTheme) {
        customThemes.removeAll { $0.id == custom.id }
        if customTheme?.id == custom.id { apply(custom.base) }
    }

    /// Shows a draft in the whole app without saving anything.
    func preview(_ draft: CustomTheme) {
        CustomLookStore.shared.look = ThemeLook(draft)
    }

    func endPreview() {
        CustomLookStore.shared.look = customTheme.map(ThemeLook.init)
    }

    /// Default options of the current theme.
    func reset() {
        if let customTheme { apply(customTheme) } else { apply(skin) }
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

extension CustomTheme {
    /// The widgets are always dark.
    var widgetColors: SharedCustomTheme {
        SharedCustomTheme(background: colors.background.dark,
                          glow: ThemeContrast.mix(colors.background.dark, colors.fill.dark, 0.35),
                          accent: colors.accent.dark)
    }
}
