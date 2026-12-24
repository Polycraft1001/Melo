import Foundation

/// Changes the theme twice a day. A theme chosen by hand stays until the next change.
@MainActor
enum AutoTheme {
    enum Key {
        static let enabled = "appearance.auto.enabled"
        static let daySkin = "appearance.auto.daySkin"
        static let nightSkin = "appearance.auto.nightSkin"
        static let dayStart = "appearance.auto.dayStart"
        static let nightStart = "appearance.auto.nightStart"
        /// Not a setting: last change made, so that each one happens once.
        static let lastApplied = "autoTheme.lastApplied"
    }

    nonisolated static let defaultDayStart = 7
    nonisolated static let defaultNightStart = 20

    /// The night may start before or after midnight.
    nonisolated static func isNight(hour: Int, dayStart: Int, nightStart: Int) -> Bool {
        dayStart <= nightStart
            ? hour < dayStart || hour >= nightStart
            : hour >= nightStart && hour < dayStart
    }

    static func applyIfNeeded(to appearance: AppearanceSettings, defaults: UserDefaults = .standard,
                              now: Date = .now, calendar: Calendar = .current) {
        guard defaults.bool(forKey: Key.enabled) else {
            defaults.removeObject(forKey: Key.lastApplied)
            return
        }
        let night = isNight(hour: calendar.component(.hour, from: now),
                            dayStart: defaults.object(forKey: Key.dayStart) as? Int ?? defaultDayStart,
                            nightStart: defaults.object(forKey: Key.nightStart) as? Int ?? defaultNightStart)
        let skin = defaults.string(forKey: night ? Key.nightSkin : Key.daySkin).flatMap(AppSkin.init(rawValue:))
            ?? (night ? .arcade : .vinyl)
        let change = "\(night ? "night" : "day"):\(skin.rawValue)"
        guard defaults.string(forKey: Key.lastApplied) != change else { return }
        defaults.set(change, forKey: Key.lastApplied)
        if appearance.customTheme != nil || appearance.skin != skin { appearance.apply(skin) }
    }
}
