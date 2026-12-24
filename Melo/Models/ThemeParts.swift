import SwiftUI

// Building blocks offered by the theme editor. Each enum is saved by its raw value:
// never rename a case, shared themes would lose it.

protocol ThemeOption: CaseIterable, Identifiable, Hashable {
    var title: LocalizedStringResource { get }
}

/// Drawing behind every screen.
enum ThemeBackdropKind: String, Codable, Sendable, ThemeOption {
    case plain, gradient, stripes, stars, wood, halftone, grid, lights, marble, popStar, danceFloor, rain
    /// Signature themes: same names as in `SignatureArt`.
    case acid, drift, warehouse, vapor, metal, glitch, manga, jazz, cathedral, woodblock

    var id: String { rawValue }

    var signature: SignatureArt? { SignatureArt(rawValue: rawValue) }

    var title: LocalizedStringResource {
        switch self {
        case .plain: "Uni"
        case .gradient: "Dégradé"
        case .stripes: "Rayures"
        case .stars: "Ciel étoilé"
        case .wood: "Veines de bois"
        case .halftone: "Points d'imprimerie"
        case .grid: "Grille"
        case .lights: "Halos"
        case .marble: "Mot géant"
        case .popStar: "Paillettes"
        case .danceFloor: "Piste de danse"
        case .rain: "Pluie"
        case .acid: SignatureArt.acid.title
        case .drift: SignatureArt.drift.title
        case .warehouse: SignatureArt.warehouse.title
        case .vapor: SignatureArt.vapor.title
        case .metal: SignatureArt.metal.title
        case .glitch: SignatureArt.glitch.title
        case .manga: SignatureArt.manga.title
        case .jazz: SignatureArt.jazz.title
        case .cathedral: SignatureArt.cathedral.title
        case .woodblock: SignatureArt.woodblock.title
        }
    }

    init(_ skin: AppSkin) {
        switch skin {
        case .vinyl: self = .wood
        case .poster: self = .halftone
        case .arcade: self = .grid
        case .aurora: self = .lights
        case .hardtekk: self = .marble
        case .whitegirl: self = .popStar
        case .disco: self = .danceFloor
        case .lofi: self = .rain
        }
    }
}

/// Cover area of the full player.
enum ThemeStageKind: String, Codable, Sendable, ThemeOption {
    case cover, polaroid, turntable, poster, screen, halo, monument, disc, mirrorBall, cassette
    /// Signature themes: same names as in `SignatureArt`.
    case acid, drift, warehouse, vapor, metal, glitch, manga, jazz, cathedral, woodblock

    var id: String { rawValue }

    var signature: SignatureArt? { SignatureArt(rawValue: rawValue) }

    var title: LocalizedStringResource {
        switch self {
        case .cover: "Pochette simple"
        case .polaroid: "Photo instantanée"
        case .turntable: "Platine vinyle"
        case .poster: "Affiche inclinée"
        case .screen: "Écran arcade"
        case .halo: "Halo coloré"
        case .monument: "Titre géant"
        case .disc: "CD et strass"
        case .mirrorBall: "Boule à facettes"
        case .cassette: "Cassette"
        case .acid: SignatureArt.acid.title
        case .drift: SignatureArt.drift.title
        case .warehouse: SignatureArt.warehouse.title
        case .vapor: SignatureArt.vapor.title
        case .metal: SignatureArt.metal.title
        case .glitch: SignatureArt.glitch.title
        case .manga: SignatureArt.manga.title
        case .jazz: SignatureArt.jazz.title
        case .cathedral: SignatureArt.cathedral.title
        case .woodblock: SignatureArt.woodblock.title
        }
    }

    init(_ skin: AppSkin) {
        switch skin {
        case .vinyl: self = .turntable
        case .poster: self = .poster
        case .arcade: self = .screen
        case .aurora: self = .halo
        case .hardtekk: self = .monument
        case .whitegirl: self = .disc
        case .disco: self = .mirrorBall
        case .lofi: self = .cassette
        }
    }
}

/// Seek bar.
enum ThemeScrubberKind: String, Codable, Sendable, ThemeOption {
    case line, groove, ink, meter, wave, halftone, gloss, lights, tape

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .line: "Ligne simple"
        case .groove: "Sillon"
        case .ink: "Barre encrée"
        case .meter: "Segments LED"
        case .wave: "Onde"
        case .halftone: "Onde en points"
        case .gloss: "Tube de gloss"
        case .lights: "Lumières de piste"
        case .tape: "Bande magnétique"
        }
    }

    init(_ skin: AppSkin) {
        switch skin {
        case .vinyl: self = .groove
        case .poster: self = .ink
        case .arcade: self = .meter
        case .aurora: self = .wave
        case .hardtekk: self = .halftone
        case .whitegirl: self = .gloss
        case .disco: self = .lights
        case .lofi: self = .tape
        }
    }
}

/// Small mark of the selected row and of the loading indicator.
enum ThemeMarkKind: String, Codable, Sendable, ThemeOption {
    case dot, block, pixels, capsule, slab, heart, sparkle, square

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .dot: "Point"
        case .block: "Bloc"
        case .pixels: "Pixels"
        case .capsule: "Capsule"
        case .slab: "Trait fin"
        case .heart: "Cœur"
        case .sparkle: "Étoile"
        case .square: "Bloc arrondi"
        }
    }

    init(_ skin: AppSkin) {
        switch skin {
        case .vinyl: self = .dot
        case .poster: self = .block
        case .arcade: self = .pixels
        case .aurora: self = .capsule
        case .hardtekk: self = .slab
        case .whitegirl: self = .heart
        case .disco: self = .sparkle
        case .lofi: self = .square
        }
    }
}

enum ThemeTypeface: String, Codable, Sendable, ThemeOption {
    case standard, serif, rounded, monospaced

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .standard: "Standard"
        case .serif: "À empattements"
        case .rounded: "Arrondie"
        case .monospaced: "Machine à écrire"
        }
    }

    var design: Font.Design {
        switch self {
        case .standard: .default
        case .serif: .serif
        case .rounded: .rounded
        case .monospaced: .monospaced
        }
    }

    var systemDesign: UIFontDescriptor.SystemDesign {
        switch self {
        case .standard: .default
        case .serif: .serif
        case .rounded: .rounded
        case .monospaced: .monospaced
        }
    }
}

enum ThemeTypeWidth: String, Codable, Sendable, ThemeOption {
    case compressed, condensed, standard, expanded

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .compressed: "Très étroite"
        case .condensed: "Étroite"
        case .standard: "Normale"
        case .expanded: "Large"
        }
    }

    var width: Font.Width {
        switch self {
        case .compressed: .compressed
        case .condensed: .condensed
        case .standard: .standard
        case .expanded: .expanded
        }
    }

    var systemWidth: UIFont.Width {
        switch self {
        case .compressed: .compressed
        case .condensed: .condensed
        case .standard: .standard
        case .expanded: .expanded
        }
    }
}

enum ThemeTypeWeight: String, Codable, Sendable, ThemeOption {
    case light, regular, medium, semibold, bold, heavy, black

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .light: "Légère"
        case .regular: "Ordinaire"
        case .medium: "Moyenne"
        case .semibold: "Demi-grasse"
        case .bold: "Grasse"
        case .heavy: "Très grasse"
        case .black: "Extra-grasse"
        }
    }

    var weight: Font.Weight {
        switch self {
        case .light: .light
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        case .black: .black
        }
    }

    var systemWeight: UIFont.Weight {
        switch self {
        case .light: .light
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        case .black: .black
        }
    }
}

enum ThemeCornerKind: String, Codable, Sendable, ThemeOption {
    case rounded, cut

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .rounded: "Arrondis"
        case .cut: "Coupés"
        }
    }

    func shape(_ size: Double) -> ThemedShape {
        self == .rounded ? .rounded(CGFloat(size)) : .cut(CGFloat(size))
    }
}

extension AppSkin: Codable {}
extension AppTheme: Codable {}
