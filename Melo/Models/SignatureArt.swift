import SwiftUI

/// Drawings of the signature themes. The raw values are also cases of `ThemeStageKind`
/// and `ThemeBackdropKind`: never rename them, shared themes would lose their drawings.
enum SignatureArt: String, CaseIterable, Identifiable, Sendable {
    case acid, drift, warehouse, vapor, metal, glitch, manga, jazz, cathedral, woodblock

    var id: String { rawValue }

    /// Giant word shown when there is no track, and behind the screens.
    var word: String {
        switch self {
        case .acid: "ACID"
        case .drift: "DRIFT"
        case .warehouse: "RAVE"
        case .vapor: "VAPOR"
        case .metal: "METAL"
        case .glitch: "GLITCH"
        case .manga: "MANGA"
        case .jazz: "JAZZ"
        case .cathedral: "REQUIEM"
        case .woodblock: "EDO"
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .acid: Self.text("Acid")
        case .drift: Self.text("Drift")
        case .warehouse: Self.text("Entrepôt")
        case .vapor: Self.text("Vaporwave")
        case .metal: Self.text("Métal")
        case .glitch: Self.text("Glitch")
        case .manga: Self.text("Manga")
        case .jazz: Self.text("Jazz 60")
        case .cathedral: Self.text("Cathédrale")
        case .woodblock: Self.text("Estampe")
        }
    }

    var tagline: LocalizedStringResource {
        switch self {
        case .acid: Self.text("Smiley fluo et ondes liquides")
        case .drift: Self.text("Phonk, feux arrière et nuit violette")
        case .warehouse: Self.text("Lasers et bandes de chantier")
        case .vapor: Self.text("Soleil rétro et grille infinie")
        case .metal: Self.text("Chrome, pointes et braises")
        case .glitch: Self.text("Signal cassé jaune et cyan")
        case .manga: Self.text("Encre noire et lignes de vitesse")
        case .jazz: Self.text("Pochette bleue des années 60")
        case .cathedral: Self.text("Vitraux, or et arc gothique")
        case .woodblock: Self.text("Vagues japonaises et soleil rouge")
        }
    }

    /// Side of the cover, as a part of the scene.
    var coverRatio: CGFloat {
        switch self {
        case .acid: 0.58
        case .drift: 0.6
        case .warehouse: 0.6
        case .vapor: 0.5
        case .metal: 0.54
        case .glitch: 0.62
        case .manga: 0.58
        case .jazz: 0.6
        case .cathedral: 0.6
        case .woodblock: 0.52
        }
    }

    private static func text(_ key: String.LocalizationValue) -> LocalizedStringResource {
        LocalizedStringResource(key, table: "Visuals")
    }
}
