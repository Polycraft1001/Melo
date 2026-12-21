import SwiftUI
import UIKit

/// Design tokens. Dark-first palette inspired by Spotify; light variants keep light mode usable.
enum Palette {
    static let background = Color(light: 0xFFFFFF, dark: 0x121212)
    /// Cards, tiles.
    static let surface = Color(light: 0xF2F2F2, dark: 0x1E1E1E)
    /// Chips, shortcut tiles, pressed states.
    static let elevated = Color(light: 0xE8E8E8, dark: 0x2A2A2A)
    static let textSecondary = Color(light: 0x6A6A6A, dark: 0xB3B3B3)
    /// Background of the full player and mini player (always dark).
    static let playerBase = Color(hex: 0x121212)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
    red: Double((hex >> 16) & 0xFF) / 255,
    green: Double((hex >> 8) & 0xFF) / 255,
    blue: Double(hex & 0xFF) / 255,
    opacity: opacity)
    }

    /// Color that follows light/dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
     UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
 })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
 self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
    green: CGFloat((hex >> 8) & 0xFF) / 255,
    blue: CGFloat(hex & 0xFF) / 255,
    alpha: 1)
    }
}

extension View {
    /// Plain list on the app background, without system grouping.
    func meloListStyle() -> some View {
 self
     .listStyle(.plain)
     .scrollContentBackground(.hidden)
     .background(Palette.background)
    }

    /// Edge-to-edge row without separator or background.
    func meloRow(top: CGFloat = 4, bottom: CGFloat = 4, trailing: CGFloat = 8) -> some View {
 self
     .listRowBackground(Color.clear)
     .listRowSeparator(.hidden)
     .listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: trailing))
    }
}
