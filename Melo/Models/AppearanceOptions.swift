import SwiftUI

// User-facing appearance options. Each enum is persisted by its raw value.

enum AppTheme: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: LocalizedStringResource {
 switch self {
 case .system: "Automatique"
        case .light: "Clair"
        case .dark: "Sombre"
 }
    }

    var colorScheme: ColorScheme? {
 switch self {
        case .system: nil
        case .light: .light
 case .dark: .dark
        }
    }
}

enum AccentChoice: String, CaseIterable, Identifiable {
    case theme, artwork, crimson, green, rose, coral, amber, mint, ocean, indigo, violet, graphite

    var id: String { rawValue }

    /// Accent of the current theme.
    static var defaultColor: Color { Palette.accent }

    /// `nil` for `.artwork`: the color comes from the current cover.
    var color: Color? {
 switch self {
        case .artwork: nil
        case .theme: Self.defaultColor
        case .crimson: Color(red: 1.0, green: 0.231, blue: 0.231)
        case .green: Color(red: 0.114, green: 0.725, blue: 0.329)
 case .rose: Color(red: 1.0, green: 0.25, blue: 0.4)
 case .coral: Color(red: 1.0, green: 0.45, blue: 0.3)
        case .amber: Color(red: 0.98, green: 0.7, blue: 0.1)
        case .mint: Color(red: 0.2, green: 0.78, blue: 0.6)
        case .ocean: Color(red: 0.15, green: 0.55, blue: 0.95)
        case .indigo: Color(red: 0.36, green: 0.36, blue: 0.95)
        case .violet: Color(red: 0.68, green: 0.35, blue: 0.95)
 case .graphite: Color(.label)
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .artwork: "Pochette"
 case .theme: "Couleur du thème"
        case .crimson: "Cramoisi"
        case .green: "Vert"
 case .rose: "Rose"
        case .coral: "Corail"
 case .amber: "Ambre"
        case .mint: "Menthe"
        case .ocean: "Océan"
        case .indigo: "Indigo"
        case .violet: "Violet"
        case .graphite: "Graphite"
 }
    }
}

enum PlayerBackgroundStyle: String, CaseIterable, Identifiable {
    case theme, artworkBlur, gradient, plain

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .theme: "Selon le thème"
        case .artworkBlur: "Pochette floutée"
        case .gradient: "Dégradé"
 case .plain: "Uni"
        }
    }

    /// Colored backgrounds always use light text.
    var forcesDarkScheme: Bool { self == .artworkBlur || self == .gradient }
}

enum ArtworkCornerStyle: String, CaseIterable, Identifiable {
    case theme, rounded, square, circle

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
 case .theme: "Selon le thème"
        case .rounded: "Arrondie"
        case .square: "Carrée"
        case .circle: "Ronde"
 }
    }

    func shape(for size: CGFloat) -> AnyShape {
 switch self {
 case .theme: AnyShape(Theme.skin.artworkShape(for: size))
        case .rounded: AnyShape(RoundedRectangle(cornerRadius: max(8, size * 0.14), style: .continuous))
        case .square: AnyShape(RoundedRectangle(cornerRadius: 2, style: .continuous))
        case .circle: AnyShape(Circle())
        }
    }
}

enum ListDensity: String, CaseIterable, Identifiable {
    case comfortable, compact

    var id: String { rawValue }

    var title: LocalizedStringResource {
 self == .comfortable ? "Confortable" : "Compacte"
    }

    var artworkSize: CGFloat { self == .comfortable ? 52 : 40 }
    var rowPadding: CGFloat { self == .comfortable ? 4 : 0 }
}

enum MiniPlayerStyle: String, CaseIterable, Identifiable {
    case floating, docked

    var id: String { rawValue }

    var title: LocalizedStringResource {
 self == .floating ? "Flottant" : "Ancré"
    }
}
