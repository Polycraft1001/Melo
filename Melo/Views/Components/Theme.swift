import SwiftUI
import UIKit

/// Design tokens, "terminal" style inspired by autismclient.com:
/// blue-black panels, crimson accent, 1 px red borders, square corners,
/// uppercase monospaced headings with wide tracking, soft red glows.
enum Palette {
    /// Window background (`--bg-window`).
    static let background = Color(light: 0xF4F4F6, dark: 0x0B0C10)
    /// Rows, cards (`--bg-row`).
    static let surface = Color(light: 0xFFFFFF, dark: 0x101116)
    /// Headers, chips, tiles (`--bg-header`).
    static let elevated = Color(light: 0xE9E9EE, dark: 0x181A20)
    /// Text fields (`--bg-field`).
    static let field = Color(light: 0xEDEDF1, dark: 0x111217)
    static let textSecondary = Color(light: 0x5E6068, dark: 0x9A9CA6)
    /// Crimson accent (`--accent`).
    static let accent = Color(hex: 0xFF3B3B)
    /// Filled buttons (`--accent-deep`).
    static let accentDeep = Color(hex: 0x8F1F24)
    /// Strong 1 px border (`--border`).
    static let border = Color(hex: 0xB32B2B)
    /// Quiet 1 px border (`--border-soft`).
    static let borderSoft = Color(hex: 0x662C2C, opacity: 0.6)
    /// Red wash behind selected rows (`--row-wash`).
    static let wash = Color(hex: 0xFF2A2A, opacity: 0.14)
    /// Glow under accent elements (`--glow-accent`).
    static let glow = Color(hex: 0xFF3B3B, opacity: 0.35)
    /// Base of the full player and mini player (always dark).
    static let playerBase = Color(hex: 0x0B0C10)

    /// Category colors (`--cat-*`), used by browse tiles.
    static let categoryColors: [Color] = [
 Color(hex: 0xFF6464), Color(hex: 0x74E8FF), Color(hex: 0xFFD86A),
 Color(hex: 0x80B9FF), Color(hex: 0xFF92D4),
    ]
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

extension Font {
    /// Monospaced, used for headings, labels and numbers.
    static func mono(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .monospaced).weight(weight)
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

    /// Uppercase monospaced heading with wide tracking (site `h2` / labels).
    func meloHeading(_ style: Font.TextStyle = .headline) -> some View {
        self
     .font(.mono(style, weight: .bold))
     .textCase(.uppercase)
     .tracking(1.6)
    }

    /// Square panel with a 1 px border; `highlighted` adds the red wash, strong border and glow.
    func meloPanel(highlighted: Bool = false, fill: Color = Palette.surface) -> some View {
 self
     .background(highlighted ? AnyShapeStyle(Palette.wash) : AnyShapeStyle(fill))
     .overlay(Rectangle().strokeBorder(highlighted ? Palette.border : Palette.borderSoft, lineWidth: 1))
     .shadow(color: highlighted ? Palette.glow : .clear, radius: 10)
    }
}

/// Thin red bar on the leading edge of the selected/playing row (site `--row-border`).
struct SelectionBar: View {
    var isOn: Bool
    var body: some View {
        Rectangle()
     .fill(isOn ? Palette.accent : .clear)
     .frame(width: 3)
     .shadow(color: isOn ? Palette.glow : .clear, radius: 6)
     .accessibilityHidden(true)
    }
}
