import Foundation

/// Dark colors of the custom theme in use, read by the widgets. Absent with an original theme.
struct SharedCustomTheme: Codable, Hashable {
    var background: UInt32
    var glow: UInt32
    var accent: UInt32

    private static let key = "widget.customTheme"

    static func load() -> SharedCustomTheme? {
        guard let data = UserDefaults(suiteName: AppGroup.identifier)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(SharedCustomTheme.self, from: data)
    }

    /// Call it before `SharedTheme.save`, which refreshes the widgets.
    static func save(_ theme: SharedCustomTheme?) {
        let defaults = UserDefaults(suiteName: AppGroup.identifier)
        if let theme, let data = try? JSONEncoder().encode(theme) {
            defaults?.set(data, forKey: key)
        } else {
            defaults?.removeObject(forKey: key)
        }
    }
}
