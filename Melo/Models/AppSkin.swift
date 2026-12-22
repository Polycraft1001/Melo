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

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
 case .vinyl: "Vinyle"
        case .poster: "Affiche"
        case .arcade: "Arcade"
        case .aurora: "Aurore"
        }
    }

    var tagline: LocalizedStringResource {
        switch self {
        case .vinyl: "Platine et bois chaud"
        case .poster: "Encre et papier"
        case .arcade: "Néons et pixels"
 case .aurora: "Verre et lumière"
        }
    }

    /// Light or dark mode in which the theme was designed.
    var preferredMode: AppTheme { self == .poster ? .light : .dark }

    var fontDesign: Font.Design {
 switch self {
        case .vinyl: .serif
        case .poster, .aurora: .default
        case .arcade: .monospaced
        }
    }

    var fontWidth: Font.Width { self == .poster ? .condensed : .standard }

    var headingWeight: Font.Weight {
        switch self {
 case .vinyl, .arcade: .bold
        case .poster: .black
        case .aurora: .light
 }
    }

    var uppercasesHeadings: Bool { self == .poster }

    // MARK: - Shapes

    var panelShape: ThemedShape {
        switch self {
        case .vinyl: .rounded(12)
        case .poster: .rounded(0)
        case .arcade: .cut(14)
        case .aurora: .rounded(28)
        }
    }

    var tileShape: ThemedShape {
 switch self {
        case .vinyl: .rounded(8)
        case .poster: .rounded(0)
        case .arcade: .cut(9)
        case .aurora: .rounded(18)
        }
    }

    /// Buttons and chips.
    var controlShape: ThemedShape {
 switch self {
        case .vinyl: .rounded(10)
        case .poster: .rounded(0)
        case .arcade: .cut(9)
        case .aurora: .rounded(1000)
 }
    }

    /// Play button.
    var playShape: ThemedShape {
 switch self {
        case .vinyl, .aurora: .rounded(1000)
        case .poster: .rounded(0)
        case .arcade: .cut(14)
        }
    }

    func artworkShape(for size: CGFloat) -> ThemedShape {
        switch self {
 case .vinyl: .rounded(max(4, size * 0.05))
        case .poster: .rounded(0)
        case .arcade: .cut(max(6, size * 0.1))
        case .aurora: .rounded(max(10, size * 0.18))
 }
    }

    var outlineWidth: CGFloat {
        switch self {
        case .vinyl, .aurora: 1
        case .poster: 2.5
        case .arcade: 1.5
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
