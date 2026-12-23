import SwiftUI
import Observation

/// Complete visual theme: colors, shapes, typeface, background and player.
enum AppSkin: String, CaseIterable, Identifiable, Sendable {
    /// 70s hi-fi: wood, cream, amber, serif type, spinning record.
    case vinyl
    /// Printed poster: paper, thick ink outlines, hard shadows, condensed type.
    case poster
    /// Arcade cabinet: neon on violet night, cut corners, monospaced type, LED meter.
    case arcade
    /// Northern lights: translucent panels, light type, flowing wave.
    case aurora
    /// Marble statue, black and white, giant narrow letters, red credits, film grain.
    case hardtekk
    /// White Girl Music: 2000s pop star, hot pink, shiny CD, rhinestones, bow and lip gloss.
    case whitegirl
    /// Dance floor: plum night, gold, mirror ball.
    case disco
    /// Rainy evening: sage green, typewriter type, cassette.
    case lofi

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
 case .vinyl: "Vinyle"
        case .poster: "Affiche"
        case .arcade: "Arcade"
        case .aurora: "Aurore"
        case .hardtekk: "Hardtekk"
        case .whitegirl: "White Girl Music"
        case .disco: "Disco"
        case .lofi: "Lo-fi"
        }
    }

    var tagline: LocalizedStringResource {
        switch self {
        case .vinyl: "Platine et bois chaud"
        case .poster: "Encre et papier"
        case .arcade: "Néons et pixels"
 case .aurora: "Verre et lumière"
        case .hardtekk: "Marbre noir et lettres géantes"
        case .whitegirl: "CD, strass et gloss des années 2000"
        case .disco: "Boule à facettes et or"
        case .lofi: "Cassette et soir de pluie"
        }
    }

    /// Light or dark mode in which the theme was designed.
    var preferredMode: AppTheme { self == .poster || self == .whitegirl ? .light : .dark }

    var fontDesign: Font.Design {
 switch self {
        case .vinyl: .serif
        case .poster, .aurora: .default
        case .arcade: .monospaced
        case .hardtekk: .default
        case .whitegirl: .rounded
        case .disco: .serif
        case .lofi: .monospaced
        }
    }

    var fontWidth: Font.Width {
        switch self {
        case .poster: .condensed
        case .hardtekk: .condensed
        default: .standard
        }
    }

    /// Headings of the Hardtekk theme are even narrower than its text.
    var headingWidth: Font.Width { self == .hardtekk ? .compressed : fontWidth }

    var headingWeight: Font.Weight {
        switch self {
 case .vinyl, .arcade: .bold
        case .poster: .black
        case .aurora: .light
        case .hardtekk: .black
        case .whitegirl: .bold
        case .disco: .heavy
        case .lofi: .semibold
 }
    }

    var uppercasesHeadings: Bool { self == .poster || self == .hardtekk }

    // MARK: - Shapes

    var panelShape: ThemedShape {
        switch self {
        case .vinyl: .rounded(12)
        case .poster: .rounded(0)
        case .arcade: .cut(14)
        case .aurora: .rounded(28)
        case .hardtekk: .rounded(0)
        case .whitegirl: .rounded(24)
        case .disco: .rounded(18)
        case .lofi: .rounded(10)
        }
    }

    var tileShape: ThemedShape {
 switch self {
        case .vinyl: .rounded(8)
        case .poster: .rounded(0)
        case .arcade: .cut(9)
        case .aurora: .rounded(18)
        case .hardtekk: .rounded(0)
        case .whitegirl: .rounded(18)
        case .disco: .rounded(14)
        case .lofi: .rounded(8)
        }
    }

    /// Buttons and chips.
    var controlShape: ThemedShape {
 switch self {
        case .vinyl: .rounded(10)
        case .poster: .rounded(0)
        case .arcade: .cut(9)
        case .aurora: .rounded(1000)
        case .hardtekk: .rounded(0)
        case .whitegirl: .rounded(1000)
        case .disco: .rounded(1000)
        case .lofi: .rounded(8)
 }
    }

    /// Play button.
    var playShape: ThemedShape {
 switch self {
        case .vinyl, .aurora: .rounded(1000)
        case .poster: .rounded(0)
        case .arcade: .cut(14)
        case .hardtekk: .rounded(0)
        case .whitegirl: .rounded(1000)
        case .disco: .rounded(1000)
        case .lofi: .rounded(14)
        }
    }

    func artworkShape(for size: CGFloat) -> ThemedShape {
        switch self {
 case .vinyl: .rounded(max(4, size * 0.05))
        case .poster: .rounded(0)
        case .arcade: .cut(max(6, size * 0.1))
        case .aurora: .rounded(max(10, size * 0.18))
        case .hardtekk: .rounded(0)
        case .whitegirl: .rounded(max(8, size * 0.14))
        case .disco: .rounded(max(6, size * 0.1))
        case .lofi: .rounded(max(4, size * 0.06))
 }
    }

    var outlineWidth: CGFloat {
        switch self {
        case .vinyl, .aurora: 1
        case .poster: 2.5
        case .arcade: 1.5
        case .hardtekk: 1
        case .whitegirl: 1.5
        case .disco: 1
        case .lofi: 1.5
        }
    }

    // MARK: - Colors

    var colors: ThemeColors {
 switch self {
        case .vinyl:
     ThemeColors(
         background: Color(light: 0xF5EBDA, dark: 0x1A120D),
  surface: Color(light: 0xFFF9EE, dark: 0x281C14),
         elevated: Color(light: 0xE8D9C0, dark: 0x3A2A1F),
  field: Color(light: 0xEFE3CF, dark: 0x2F2219),
         solid: Color(light: 0xFFF9EE, dark: 0x33251B),
         textSecondary: Color(light: 0x6B5443, dark: 0xC2AC96),
         accent: Color(light: 0x9A430D, dark: 0xE9A23B),
  fill: Color(hex: 0xE9A23B),
         onFill: Color(hex: 0x2A1703),
  second: Color(light: 0xA83E1C, dark: 0xE07B57),
         outline: Color(light: 0x8A6A4E, dark: 0xC79B6B, opacity: 0.35))
 case .poster:
            ThemeColors(
  background: Color(light: 0xF4F1E8, dark: 0x141414),
  surface: Color(light: 0xFFFFFF, dark: 0x1F1F1F),
         elevated: Color(light: 0xFFD93B, dark: 0x343434),
  field: Color(light: 0xFFFFFF, dark: 0x1F1F1F),
  solid: Color(light: 0xFFFFFF, dark: 0x262626),
  textSecondary: Color(light: 0x4A4A4A, dark: 0xC4C1B8),
         accent: Color(light: 0xC41D0C, dark: 0xFF6A55),
         fill: Color(hex: 0xFF5A40),
  onFill: Color(hex: 0x000000),
  second: Color(light: 0x1F44D6, dark: 0x8FA6FF),
  outline: Color(light: 0x111111, dark: 0xF4F1E8))
        case .arcade:
     ThemeColors(
         background: Color(light: 0xECEBFA, dark: 0x08061A),
         surface: Color(light: 0xFFFFFF, dark: 0x130F30),
  elevated: Color(light: 0xDAD6F5, dark: 0x221A4E),
         field: Color(light: 0xE4E1F8, dark: 0x19143C),
         solid: Color(light: 0xFFFFFF, dark: 0x1A1440),
         textSecondary: Color(light: 0x54498A, dark: 0xB0A8E0),
  accent: Color(light: 0xA80F78, dark: 0xFF5CC8),
         fill: Color(hex: 0xFF5CC8),
         onFill: Color(hex: 0x1F0018),
         second: Color(light: 0x006B79, dark: 0x35F0E0),
         outline: Color(light: 0x006B79, dark: 0x35F0E0, opacity: 0.55))
        case .aurora:
     ThemeColors(
         background: Color(light: 0xEAF1F8, dark: 0x0A1224),
  surface: Color(light: 0xFFFFFF, dark: 0xFFFFFF, opacity: 0.6, darkOpacity: 0.08),
         elevated: Color(light: 0xFFFFFF, dark: 0xFFFFFF, opacity: 0.8, darkOpacity: 0.13),
         field: Color(light: 0xFFFFFF, dark: 0xFFFFFF, opacity: 0.7, darkOpacity: 0.1),
         solid: Color(light: 0xF8FBFE, dark: 0x1B2740),
         textSecondary: Color(light: 0x48596E, dark: 0xAFC0D6),
         accent: Color(light: 0x0B6660, dark: 0x8FF0D0),
  fill: Color(hex: 0x8FF0D0),
         onFill: Color(hex: 0x04241C),
  second: Color(light: 0x6248B8, dark: 0xB7A4FF),
         outline: Color(light: 0x7D93AD, dark: 0xFFFFFF, opacity: 0.25, darkOpacity: 0.16))
        case .hardtekk:
     ThemeColors(
         background: Color(light: 0xE9E9E7, dark: 0x0A0A0A),
         surface: Color(light: 0xFAFAF9, dark: 0x161616),
  elevated: Color(light: 0xD2D2D0, dark: 0x292929),
         field: Color(light: 0xDDDDDB, dark: 0x1E1E1E),
         solid: Color(light: 0xF5F5F4, dark: 0x1B1B1B),
         textSecondary: Color(light: 0x4A4A4A, dark: 0xADADAD),
  accent: Color(light: 0xB00012, dark: 0xFF4545),
         fill: Color(hex: 0xD91C26),
         onFill: Color(hex: 0xFFFFFF),
         second: Color(light: 0x3A3A3A, dark: 0xC9C9C9),
         outline: Color(light: 0x2A2A2A, dark: 0xFFFFFF, opacity: 0.35, darkOpacity: 0.2))
        case .whitegirl:
     ThemeColors(
         background: Color(light: 0xFFE3F1, dark: 0x26061A),
  surface: Color(light: 0xFFFFFF, dark: 0x3A0F2A),
         elevated: Color(light: 0xFFC4E2, dark: 0x541A3E),
  field: Color(light: 0xFFD6EB, dark: 0x451433),
         solid: Color(light: 0xFFF7FB, dark: 0x431230),
         textSecondary: Color(light: 0x8A2C5E, dark: 0xF0B3D3),
         accent: Color(light: 0xB80064, dark: 0xFF7CC4),
  fill: Color(hex: 0xFF3DA5),
         onFill: Color(hex: 0x300019),
  second: Color(light: 0x7A4FB5, dark: 0xCDB8FF),
         outline: Color(light: 0xFF3DA5, dark: 0xFF7CC4, opacity: 0.5))
        case .disco:
     ThemeColors(
  background: Color(light: 0xF8EFE6, dark: 0x170A24),
  surface: Color(light: 0xFFFFFF, dark: 0x25123A),
  elevated: Color(light: 0xEBDCF0, dark: 0x381D55),
  field: Color(light: 0xF0E4F3, dark: 0x2D1645),
  solid: Color(light: 0xFFFBF5, dark: 0x2F184A),
  textSecondary: Color(light: 0x5F4A70, dark: 0xC9B3DC),
  accent: Color(light: 0x7A4E00, dark: 0xFFD166),
  fill: Color(hex: 0xFFD166),
  onFill: Color(hex: 0x2B1700),
  second: Color(light: 0x9A1FA0, dark: 0xFF7AE0),
  outline: Color(light: 0x8A6420, dark: 0xFFD166, opacity: 0.4))
        case .lofi:
     ThemeColors(
  background: Color(light: 0xEFEBDD, dark: 0x1A211E),
  surface: Color(light: 0xFAF7EC, dark: 0x242D29),
  elevated: Color(light: 0xDDE0CC, dark: 0x33403A),
  field: Color(light: 0xE5E4D3, dark: 0x2B3631),
  solid: Color(light: 0xFAF7EC, dark: 0x2C3732),
  textSecondary: Color(light: 0x55604F, dark: 0xAEBDB2),
  accent: Color(light: 0x2F6148, dark: 0xA9D6B4),
  fill: Color(hex: 0xA9D6B4),
  onFill: Color(hex: 0x10281A),
  second: Color(light: 0x9B4A34, dark: 0xF0A88C),
  outline: Color(light: 0x6F7D68, dark: 0xA9D6B4, opacity: 0.35))
        }
    }
}

struct ThemeColors {
    /// Window background.
    let background: Color
    /// Rows, cards.
    let surface: Color
    /// Chips, tiles.
    let elevated: Color
    /// Text fields.
    let field: Color
    /// Opaque panel floating above content (mini player).
    let solid: Color
    let textSecondary: Color
    /// Readable on `background` in both modes.
    let accent: Color
    /// Filled buttons, always used with `onFill`.
    let fill: Color
    let onFill: Color
    /// Second color of the theme.
    let second: Color
    let outline: Color
}

/// Theme currently applied. Observable, so every view body that reads `Palette`
/// is refreshed when it changes. Written on the main thread only (`AppearanceSettings`).
@Observable
final class ThemeStore: @unchecked Sendable {
    static let shared = ThemeStore()
    var skin: AppSkin = .vinyl
}

/// Rectangle with round or cut corners.
struct ThemedShape: InsettableShape {
    enum Corner { case rounded, cut }

    var corner: Corner
    var size: CGFloat
    var inset: CGFloat = 0

    static func rounded(_ radius: CGFloat) -> ThemedShape { ThemedShape(corner: .rounded, size: radius) }
    static func cut(_ size: CGFloat) -> ThemedShape { ThemedShape(corner: .cut, size: size) }

    func inset(by amount: CGFloat) -> ThemedShape {
        var copy = self
 copy.inset += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
 guard r.width > 0, r.height > 0 else { return Path() }
 let limit = min(r.width, r.height) / 2
 switch corner {
        case .rounded:
     return Path(roundedRect: r, cornerRadius: min(max(size - inset, 0), limit), style: .continuous)
        case .cut:
     // Only two opposite corners are cut, like an arcade panel.
     let c = min(size, limit)
            var path = Path()
     path.move(to: CGPoint(x: r.minX + c, y: r.minY))
     path.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            path.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
     path.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
     path.addLine(to: CGPoint(x: r.minX, y: r.maxY))
     path.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
     path.closeSubpath()
     return path
 }
    }
}
