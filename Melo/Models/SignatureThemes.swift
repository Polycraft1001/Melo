import SwiftUI

/// Ready-made themes with their own illustrated scenes. They are `CustomTheme` values with fixed
/// identifiers: never saved in "Mes thèmes", so they cannot be edited nor deleted, only copied.
enum SignatureThemes {
    static let all: [CustomTheme] = SignatureArt.allCases.map(make)

    static func theme(_ art: SignatureArt) -> CustomTheme {
        all.first { $0.id == identifier(art) } ?? make(art)
    }

    static func contains(_ theme: CustomTheme) -> Bool {
        all.contains { $0.id == theme.id }
    }

    /// Never change these values: the theme in use is remembered by its identifier.
    private static func identifier(_ art: SignatureArt) -> UUID {
        let number: Int
        switch art {
        case .acid: number = 1
        case .drift: number = 2
        case .warehouse: number = 3
        case .vapor: number = 4
        case .metal: number = 5
        case .glitch: number = 6
        case .manga: number = 7
        case .jazz: number = 8
        case .cathedral: number = 9
        case .woodblock: number = 10
        }
        let text = "4D454C4F-0000-4000-8000-" + String(format: "%012d", number)
        return UUID(uuidString: text) ?? UUID()
    }

    private static func make(_ art: SignatureArt) -> CustomTheme {
        var theme = CustomTheme()
        theme.id = identifier(art)
        theme.name = String(localized: art.title)
        theme.stage = ThemeStageKind(rawValue: art.rawValue) ?? .cover
        theme.backdrop = ThemeBackdropKind(rawValue: art.rawValue) ?? .gradient
        theme.backdropWord = art.word
        theme.mode = .dark
        switch art {
        case .acid:
            theme.base = .arcade
            theme.colors = colors(0xE4FF1A, onFill: 0x101400, background: 0x0B0D02, surface: 0x181C06, elevated: 0x2B330A,
                                  text: 0xC5CF93, accent: 0xE4FF1A, second: 0xFF4FB8, outline: 0xE4FF1A)
            type(&theme, .rounded, heading: .standard, weight: .black, capitals: true)
            shapes(&theme, panel: 26, tile: 20, control: 40, play: 40, artwork: 0.12, outline: 2)
            theme.scrubber = .wave
            theme.mark = .dot
        case .drift:
            theme.base = .hardtekk
            theme.colors = colors(0x8F45FF, onFill: 0xFFFFFF, background: 0x07060D, surface: 0x14111F, elevated: 0x261F3B,
                                  text: 0xB7AED0, accent: 0xB98CFF, second: 0xFF2E4D, outline: 0x9A6BFF)
            type(&theme, .standard, text: .condensed, heading: .expanded, weight: .black, capitals: true)
            shapes(&theme, .cut, panel: 16, tile: 10, control: 10, play: 18, artwork: 0.08, outline: 1)
            theme.scrubber = .meter
            theme.mark = .slab
        case .warehouse:
            theme.base = .hardtekk
            theme.colors = colors(0xFFC400, onFill: 0x141000, background: 0x0E0F10, surface: 0x1A1C1E, elevated: 0x2D3033,
                                  text: 0xB5BABF, accent: 0xFFC400, second: 0x39FF88, outline: 0xFFC400)
            type(&theme, .monospaced, heading: .standard, weight: .heavy, capitals: true)
            shapes(&theme, panel: 2, tile: 2, control: 2, play: 2, artwork: 0, outline: 1.5)
            theme.outlinesControls = true
            theme.scrubber = .ink
            theme.mark = .block
        case .vapor:
            theme.base = .arcade
            theme.colors = colors(0xFF71CE, onFill: 0x2B0020, background: 0x1A0B3B, surface: 0x2A1557, elevated: 0x432279,
                                  text: 0xD3BDF2, accent: 0xFF8AD8, second: 0x2DE2FF, outline: 0x2DE2FF)
            type(&theme, .serif, heading: .expanded, weight: .bold, capitals: false)
            shapes(&theme, panel: 6, tile: 6, control: 6, play: 40, artwork: 0.02, outline: 1.5)
            theme.scrubber = .lights
            theme.mark = .sparkle
        case .metal:
            theme.base = .hardtekk
            theme.colors = colors(0xD43A12, onFill: 0xFFFFFF, background: 0x080808, surface: 0x151414, elevated: 0x2A2626,
                                  text: 0xB4ACA8, accent: 0xFF6A3D, second: 0xC8CDD2, outline: 0x9A9FA5)
            type(&theme, .serif, text: .condensed, heading: .compressed, weight: .black, capitals: true)
            shapes(&theme, .cut, panel: 12, tile: 8, control: 8, play: 22, artwork: 0, outline: 1.5)
            theme.outlinesControls = true
            theme.scrubber = .halftone
            theme.mark = .slab
        case .glitch:
            theme.base = .arcade
            theme.colors = colors(0xFCEE0A, onFill: 0x111100, background: 0x050507, surface: 0x121218, elevated: 0x242430,
                                  text: 0xAEB0C0, accent: 0xFCEE0A, second: 0x00F0FF, outline: 0x00F0FF)
            type(&theme, .monospaced, text: .condensed, heading: .condensed, weight: .black, capitals: true)
            shapes(&theme, .cut, panel: 20, tile: 12, control: 10, play: 20, artwork: 0.08, outline: 1)
            theme.outlinesControls = true
            theme.scrubber = .meter
            theme.mark = .pixels
        case .manga:
            theme.base = .poster
            theme.mode = .light
            theme.colors = colors(0xE60023, onFill: 0xFFFFFF, background: 0xFFFFFF, surface: 0xF6F6F6, elevated: 0xE4E4E4,
                                  text: 0x444444, accent: 0xC4001A, second: 0x111111, outline: 0x111111, isLight: true)
            type(&theme, .standard, text: .condensed, heading: .compressed, weight: .black, capitals: true)
            shapes(&theme, panel: 0, tile: 0, control: 0, play: 40, artwork: 0, outline: 3)
            theme.outlineOpacity = 1
            theme.hasHardShadow = true
            theme.outlinesControls = true
            theme.scrubber = .ink
            theme.mark = .block
        case .jazz:
            theme.base = .vinyl
            theme.colors = colors(0xFF7A1A, onFill: 0x1E0C00, background: 0x061A33, surface: 0x0C2748, elevated: 0x163B66,
                                  text: 0xA9C2DC, accent: 0xFF9F45, second: 0xF3E9D2, outline: 0xF3E9D2)
            type(&theme, .standard, heading: .condensed, weight: .heavy, capitals: false)
            shapes(&theme, panel: 0, tile: 0, control: 0, play: 40, artwork: 0, outline: 0)
            theme.scrubber = .groove
            theme.mark = .dot
        case .cathedral:
            theme.base = .disco
            theme.colors = colors(0xE0B04A, onFill: 0x221500, background: 0x0D0714, surface: 0x1B1028, elevated: 0x312046,
                                  text: 0xC4B2D6, accent: 0xE9C46A, second: 0x5FA8FF, outline: 0xE0B04A)
            type(&theme, .serif, heading: .condensed, weight: .bold, capitals: false)
            shapes(&theme, panel: 20, tile: 16, control: 20, play: 40, artwork: 0.1, outline: 1)
            theme.scrubber = .lights
            theme.mark = .sparkle
        case .woodblock:
            theme.base = .poster
            theme.mode = .light
            theme.colors = colors(0xC73A26, onFill: 0xFFFFFF, background: 0xF3E8D0, surface: 0xFBF4E2, elevated: 0xE3D3B0,
                                  text: 0x59503F, accent: 0xA92A1B, second: 0x1D3F72, outline: 0x1D2B44, isLight: true)
            type(&theme, .serif, heading: .standard, weight: .bold, capitals: false)
            shapes(&theme, panel: 3, tile: 3, control: 3, play: 40, artwork: 0, outline: 1)
            theme.scrubber = .wave
            theme.mark = .dot
        }
        return theme.sanitized()
    }

    private static func type(_ theme: inout CustomTheme, _ face: ThemeTypeface, text: ThemeTypeWidth = .standard,
                             heading: ThemeTypeWidth, weight: ThemeTypeWeight, capitals: Bool) {
        theme.typeface = face
        theme.textWidth = text
        theme.headingWidth = heading
        theme.headingWeight = weight
        theme.uppercasesHeadings = capitals
    }

    private static func shapes(_ theme: inout CustomTheme, _ corner: ThemeCornerKind = .rounded, panel: Double,
                               tile: Double, control: Double, play: Double, artwork: Double, outline: Double) {
        theme.corner = corner
        theme.panelRadius = panel
        theme.tileRadius = tile
        theme.controlRadius = control
        theme.playRadius = play
        theme.artworkRatio = artwork
        theme.outlineWidth = outline
    }

    /// The colors are given for the mode of the theme; the other mode is generated.
    /// Colors that could not be read are corrected.
    private static func colors(_ fill: UInt32, onFill: UInt32, background: UInt32, surface: UInt32, elevated: UInt32,
                               text: UInt32, accent: UInt32, second: UInt32, outline: UInt32,
                               isLight: Bool = false) -> CustomTheme.Colors {
        let mode: WritableKeyPath<CustomTheme.HexPair, UInt32> = isLight ? \.light : \.dark
        var colors = CustomTheme.Colors.generated(from: fill)
        colors.background[keyPath: mode] = background
        colors.surface[keyPath: mode] = surface
        colors.elevated[keyPath: mode] = elevated
        colors.field[keyPath: mode] = ThemeContrast.mix(surface, elevated, 0.5)
        colors.solid[keyPath: mode] = ThemeContrast.mix(surface, elevated, 0.3)
        colors.textSecondary[keyPath: mode] = text
        colors.accent[keyPath: mode] = accent
        colors.onFill[keyPath: mode] = onFill
        colors.second[keyPath: mode] = second
        colors.outline[keyPath: mode] = outline
        return colors.madeReadable()
    }
}
