import SwiftUI
import UIKit

/// Shortcut to the theme currently applied: an original one (`AppSkin`) or a custom one (`CustomTheme`).
enum Theme {
    static var skin: ThemeLook {
        CustomLookStore.shared.look ?? .original(ThemeStore.shared.skin)
    }

    /// Navigation bar titles are drawn by UIKit: they need their own fonts.
    @MainActor static func applyNavigationBarFonts() {
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: navigationFont(size: 34)]
        bar.titleTextAttributes = [.font: navigationFont(size: 17)]
    }

    private static func navigationFont(size: CGFloat) -> UIFont {
        let look = skin
        if let type = look.barType {
            let font = UIFont.systemFont(ofSize: size, weight: type.weight.systemWeight, width: type.width.systemWidth)
            guard type.face != .standard else { return font }
            return font.fontDescriptor.withDesign(type.face.systemDesign).map { UIFont(descriptor: $0, size: size) } ?? font
        }
        switch look.base {
        case .vinyl:
            let font = UIFont.systemFont(ofSize: size, weight: .bold)
            return font.fontDescriptor.withDesign(.serif).map { UIFont(descriptor: $0, size: size) } ?? font
        case .poster:
            return UIFont.systemFont(ofSize: size, weight: .black, width: .condensed)
        case .arcade:
            return UIFont.monospacedSystemFont(ofSize: size * 0.88, weight: .bold)
        case .aurora:
            return UIFont.systemFont(ofSize: size, weight: size > 20 ? .light : .medium)
        case .hardtekk:
            return UIFont.systemFont(ofSize: size * 1.1, weight: .black, width: .compressed)
        case .whitegirl:
            let font = UIFont.systemFont(ofSize: size, weight: .bold)
            return font.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? font
        case .disco:
            let font = UIFont.systemFont(ofSize: size, weight: .heavy)
            return font.fontDescriptor.withDesign(.serif).map { UIFont(descriptor: $0, size: size) } ?? font
        case .lofi:
            return UIFont.monospacedSystemFont(ofSize: size * 0.88, weight: .semibold)
        }
    }
}

/// Colors of the current theme.
enum Palette {
    private static var colors: ThemeColors { Theme.skin.colors }

    static var background: Color { colors.background }
    static var surface: Color { colors.surface }
    static var elevated: Color { colors.elevated }
    static var field: Color { colors.field }
    static var solid: Color { colors.solid }
    static var textSecondary: Color { colors.textSecondary }
    static var accent: Color { colors.accent }
    /// Filled buttons, always used with `onAccent`.
    static var accentDeep: Color { colors.fill }
    static var onAccent: Color { colors.onFill }
    static var second: Color { colors.second }
    /// Outline of a selected element.
    static var border: Color { colors.accent }
    /// Outline of panels.
    static var borderSoft: Color { colors.outline }
    /// Wash behind selected rows.
    static var wash: Color { colors.fill.opacity(0.18) }

    /// Colors used by browse tiles, readable in both modes.
    static let categoryColors: [Color] = [
        Color(light: 0xB83E12, dark: 0xFF9664), Color(light: 0x5B7309, dark: 0xD2E86A),
        Color(light: 0x1F7A4D, dark: 0x8FE0B0), Color(light: 0xBD2C48, dark: 0xFF8095),
        Color(light: 0x7A4AA8, dark: 0xCDA8F0),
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

    /// Color that follows light/dark mode. `darkOpacity` defaults to `opacity`.
    init(light: UInt32, dark: UInt32, opacity: CGFloat = 1, darkOpacity: CGFloat? = nil) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hex: dark).withAlphaComponent(darkOpacity ?? opacity)
                : UIColor(hex: light).withAlphaComponent(opacity)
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
    /// Typeface of the current theme, used for headings, labels and numbers.
    static func melo(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: Theme.skin.fontDesign).weight(weight).width(Theme.skin.fontWidth)
    }
}

extension View {
    /// Plain list on the theme background, without system grouping.
    func meloListStyle() -> some View {
        self
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background { ThemeBackground() }
    }

    /// Edge-to-edge row without separator or background.
    func meloRow(top: CGFloat = 4, bottom: CGFloat = 4, trailing: CGFloat = 8) -> some View {
        self
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: trailing))
    }

    /// Heading in the typeface and weight of the theme.
    func meloHeading(_ style: Font.TextStyle = .headline) -> some View {
        self
            .font(.melo(style, weight: Theme.skin.headingWeight).width(Theme.skin.headingWidth))
            .textCase(Theme.skin.uppercasesHeadings ? .uppercase : nil)
    }

    /// Panel of the current theme. The poster theme adds a hard ink shadow.
    func meloPanel(highlighted: Bool = false, fill: Color = Palette.surface,
                   shape: ThemedShape = Theme.skin.panelShape) -> some View {
        self
            .background {
                shape.fill(fill)
                if highlighted { shape.fill(Palette.wash) }
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(highlighted ? Palette.border : Palette.borderSoft,
                                        lineWidth: Theme.skin.outlineWidth))
            .background {
                if Theme.skin.hasHardShadow { shape.fill(Palette.borderSoft).offset(x: 4, y: 4) }
            }
    }
}

/// Small mark of the theme: dot, ink block, pixels or capsule.
struct ThemeMark: Shape {
    func path(in rect: CGRect) -> Path {
        switch Theme.skin.mark {
        case .dot:
            let side = min(rect.width, rect.height)
            return Path(ellipseIn: CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side))
        case .block:
            return Path(rect)
        case .pixels:
            let height = rect.height * 0.42
            var path = Path(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: height))
            path.addRect(CGRect(x: rect.minX, y: rect.maxY - height, width: rect.width, height: height))
            return path
        case .capsule:
            return Path(roundedRect: rect, cornerRadius: min(rect.width, rect.height) / 2)
        case .slab:
            return Path(rect.insetBy(dx: rect.width * 0.25, dy: 0))
        case .heart:
            let side = max(rect.width, min(rect.height, 10))
            return HeartShape().path(in: CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side))
        case .sparkle:
            return SparkleShape().path(in: rect)
        case .square:
            return Path(roundedRect: rect, cornerRadius: 2)
        }
    }
}

/// Mark on the leading edge of the selected/playing row.
struct SelectionBar: View {
    var isOn: Bool
    var body: some View {
        ThemeMark()
            .fill(isOn ? Palette.accent : .clear)
            .frame(width: 6, height: 14)
            .accessibilityHidden(true)
    }
}
