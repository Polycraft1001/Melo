import SwiftUI
import UIKit

/// Design tokens, "melon" identity (Melo → melon): deep rind greens for the surfaces,
/// orange flesh for the accent, cream text, round shapes and seeds as indicators.
enum Palette {
    /// Window background: rind at night, pale flesh by day.
    static let background = Color(light: 0xF3F6EA, dark: 0x0C1712)
    /// Rows, cards.
    static let surface = Color(light: 0xFFFFFF, dark: 0x14241C)
    /// Chips, tiles.
    static let elevated = Color(light: 0xE3EBD5, dark: 0x1D3328)
    /// Text fields.
    static let field = Color(light: 0xE9EFDD, dark: 0x182B21)
    static let textSecondary = Color(light: 0x4F6155, dark: 0xA3B8A9)
    /// Melon flesh. Darker in light mode so that text stays readable.
    static let accent = Color(light: 0xB83E12, dark: 0xFF9664)
    /// Filled buttons, always used with `onAccent`.
    static let accentDeep = Color(hex: 0xFF9664)
    /// Text and symbols on top of `accentDeep`.
    static let onAccent = Color(hex: 0x2B1206)
    /// Outline of a selected element.
    static let border = Color(light: 0xB83E12, dark: 0xFF9664, opacity: 0.55)
    /// Quiet outline, rind green.
    static let borderSoft = Color(light: 0x2F6B4A, dark: 0x8FCFA5, opacity: 0.18)
    /// Flesh wash behind selected rows.
    static let wash = Color(light: 0xFF9664, dark: 0xFF9664, opacity: 0.16)
    /// Soft shadow under accent elements.
    static let glow = Color(hex: 0xFF9664, opacity: 0.25)
    /// Light green of the rind, used by the player ring.
    static let rind = Color(hex: 0x8FCFA5)
    /// Base of the full player and mini player (always dark).
    static let playerBase = Color(hex: 0x0C1712)

    /// Fruit colors used by browse tiles: melon, lime, honeydew, watermelon, plum.
    static let categoryColors: [Color] = [
        Color(light: 0xB83E12, dark: 0xFF9664), Color(light: 0x5B7309, dark: 0xD2E86A),
        Color(light: 0x1F7A4D, dark: 0x8FE0B0), Color(light: 0xBD2C48, dark: 0xFF8095),
 Color(light: 0x7A4AA8, dark: 0xCDA8F0),
    ]
}

/// Corner radii shared by every screen.
enum Radius {
    static let panel: CGFloat = 20
    static let tile: CGFloat = 14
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
    init(light: UInt32, dark: UInt32, opacity: CGFloat = 1) {
        self.init(uiColor: UIColor { traits in
     UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light).withAlphaComponent(opacity)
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
    /// Rounded face of the app, used for headings, labels and numbers.
    static func melo(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .rounded).weight(weight)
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

    /// Heavy rounded heading, sentence case.
    func meloHeading(_ style: Font.TextStyle = .headline) -> some View {
 self.font(.melo(style, weight: .heavy))
    }

    /// Soft rounded panel; `highlighted` adds the flesh wash and an accent outline.
    func meloPanel(highlighted: Bool = false, fill: Color = Palette.surface,
     radius: CGFloat = Radius.panel) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return self
     .background {
         shape.fill(fill)
         if highlighted { shape.fill(Palette.wash) }
            }
     .clipShape(shape)
     .overlay(shape.strokeBorder(highlighted ? Palette.border : Palette.borderSoft, lineWidth: 1))
    }
}

/// Seed on the leading edge of the selected/playing row.
struct SelectionBar: View {
    var isOn: Bool
    var body: some View {
 SeedShape()
     .fill(isOn ? Palette.accent : .clear)
     .frame(width: 6, height: 12)
     .accessibilityHidden(true)
    }
}
