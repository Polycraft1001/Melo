import SwiftUI

/// Theme made by the user. The 8 original themes (`AppSkin`) are never modified:
/// a custom theme is always a separate copy.
struct CustomTheme: Hashable, Identifiable, Sendable {
    /// One color for light mode, one for dark mode (0xRRGGBB).
    struct HexPair: Hashable, Sendable {
        var light: UInt32
        var dark: UInt32
    }

    struct Colors: Codable, Hashable, Sendable {
        var background: HexPair
        var surface: HexPair
        var elevated: HexPair
        var field: HexPair
        var solid: HexPair
        var textSecondary: HexPair
        var accent: HexPair
        var fill: HexPair
        var onFill: HexPair
        var second: HexPair
        var outline: HexPair
    }

    static let nameLimit = 40
    static let wordLimit = 9

    var id = UUID()
    var name = ""
    /// Original theme it comes from: gives the emblem, the app icon and the style of the widgets.
    var base = AppSkin.vinyl
    var mode = AppTheme.system
    var colors = Colors.generated(from: 0x7C5CFF)

    // Type
    var typeface = ThemeTypeface.standard
    var textWidth = ThemeTypeWidth.standard
    var headingWidth = ThemeTypeWidth.standard
    var headingWeight = ThemeTypeWeight.bold
    var uppercasesHeadings = false

    // Shapes
    var corner = ThemeCornerKind.rounded
    var panelRadius = 16.0
    var tileRadius = 12.0
    var controlRadius = 24.0
    var playRadius = 40.0
    /// Corner of the covers, as a part of their size. 0.5 is a circle.
    var artworkRatio = 0.1
    var outlineWidth = 1.0
    var outlineOpacity = 0.35
    var panelOpacity = 1.0
    var hasHardShadow = false
    var outlinesControls = false

    // Drawings
    var backdrop = ThemeBackdropKind.gradient
    var backdropStrength = 1.0
    /// Only used by the giant word background.
    var backdropWord = "MELO"
    var stage = ThemeStageKind.cover
    var stageScale = 1.0
    var scrubber = ThemeScrubberKind.line
    var mark = ThemeMarkKind.capsule
}

// MARK: - Copy of an original theme

extension CustomTheme {
    /// Starting point of the editor: same look as `skin`, every value can then be changed.
    @MainActor
    init(copying skin: AppSkin) {
        self.init()
        let source = skin.colors
        name = String(localized: "\(String(localized: skin.title)) perso")
        base = skin
        mode = skin.preferredMode

        let background = HexPair(light: Self.resolve(source.background, .light).hex,
                                 dark: Self.resolve(source.background, .dark).hex)
        // Translucent panels are flattened on the background, so that they can be edited.
        func flat(_ color: Color) -> HexPair {
            let light = Self.resolve(color, .light), dark = Self.resolve(color, .dark)
            return HexPair(light: ThemeContrast.mix(background.light, light.hex, light.alpha),
                           dark: ThemeContrast.mix(background.dark, dark.hex, dark.alpha))
        }
        func plain(_ color: Color) -> HexPair {
            HexPair(light: Self.resolve(color, .light).hex, dark: Self.resolve(color, .dark).hex)
        }
        colors = Colors(background: background, surface: flat(source.surface), elevated: flat(source.elevated),
                        field: flat(source.field), solid: flat(source.solid),
                        textSecondary: plain(source.textSecondary), accent: plain(source.accent),
                        fill: plain(source.fill), onFill: plain(source.onFill),
                        second: plain(source.second), outline: plain(source.outline))
        outlineOpacity = Self.resolve(source.outline, skin.preferredMode == .light ? .light : .dark).alpha

        switch skin {
        case .vinyl, .disco: typeface = .serif
        case .arcade, .lofi: typeface = .monospaced
        case .whitegirl: typeface = .rounded
        case .poster, .aurora, .hardtekk: typeface = .standard
        }
        textWidth = skin == .poster || skin == .hardtekk ? .condensed : .standard
        headingWidth = skin == .hardtekk ? .compressed : textWidth
        headingWeight = ThemeTypeWeight.allCases.first { $0.weight == skin.headingWeight } ?? .bold
        uppercasesHeadings = skin.uppercasesHeadings

        corner = skin.panelShape.corner == .cut ? .cut : .rounded
        panelRadius = Double(skin.panelShape.size)
        tileRadius = Double(skin.tileShape.size)
        controlRadius = Double(skin.controlShape.size)
        playRadius = Double(skin.playShape.size)
        artworkRatio = Double(skin.artworkShape(for: 1_000).size) / 1_000
        outlineWidth = Double(skin.outlineWidth)
        hasHardShadow = skin == .poster
        outlinesControls = [.poster, .arcade, .hardtekk].contains(skin)

        backdrop = ThemeBackdropKind(skin)
        backdropWord = skin == .hardtekk ? "HARDTEKK" : "MELO"
        stage = ThemeStageKind(skin)
        scrubber = ThemeScrubberKind(skin)
        mark = ThemeMarkKind(skin)
        self = sanitized()
    }

    @MainActor
    private static func resolve(_ color: Color, _ style: UIUserInterfaceStyle) -> (hex: UInt32, alpha: Double) {
        let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        return (resolved.hexValue, Double(resolved.cgColor.alpha))
    }

    /// Independent copy of this theme.
    func duplicated() -> CustomTheme {
        var copy = self
        copy.id = UUID()
        copy.name = String(localized: "\(name) copie")
        return copy.sanitized()
    }

    /// Values kept in the range of the editor, whatever a received file contains.
    func sanitized() -> CustomTheme {
        func clamp(_ value: Double, _ range: ClosedRange<Double>) -> Double {
            guard value.isFinite else { return range.lowerBound }
            return (min(max(value, range.lowerBound), range.upperBound) * 100).rounded() / 100
        }
        var copy = self
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.name = trimmed.isEmpty ? String(localized: "Mon thème") : String(trimmed.prefix(Self.nameLimit))
        let word = backdropWord.filter { $0.isLetter || $0.isNumber }
        copy.backdropWord = word.isEmpty ? "MELO" : String(word.prefix(Self.wordLimit)).uppercased()
        copy.panelRadius = clamp(panelRadius, 0...40)
        copy.tileRadius = clamp(tileRadius, 0...40)
        copy.controlRadius = clamp(controlRadius, 0...40)
        copy.playRadius = clamp(playRadius, 0...40)
        copy.artworkRatio = clamp(artworkRatio, 0...0.5)
        copy.outlineWidth = clamp(outlineWidth, 0...5)
        copy.outlineOpacity = clamp(outlineOpacity, 0...1)
        copy.panelOpacity = clamp(panelOpacity, 0.2...1)
        copy.backdropStrength = clamp(backdropStrength, 0...1)
        copy.stageScale = clamp(stageScale, 0.6...1)
        return copy
    }
}

// MARK: - Colors

extension CustomTheme.Colors {
    /// Whole palette, light and dark, built from one color.
    static func generated(from seed: UInt32) -> CustomTheme.Colors {
        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        UIColor(hex: seed).getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        let baseHue = hue
        // A grey seed gives a grey palette.
        let strength = min(1, saturation * 1.5)
        func tone(_ saturation: CGFloat, _ brightness: CGFloat, shift: CGFloat = 0) -> UInt32 {
            UIColor(hue: (baseHue + shift).truncatingRemainder(dividingBy: 1), saturation: saturation * strength,
                    brightness: brightness, alpha: 1).hexValue
        }
        func pair(_ light: UInt32, _ dark: UInt32) -> CustomTheme.HexPair { .init(light: light, dark: dark) }
        return CustomTheme.Colors(
            background: pair(tone(0.06, 0.97), tone(0.55, 0.1)),
            surface: pair(tone(0.02, 1), tone(0.5, 0.17)),
            elevated: pair(tone(0.16, 0.95), tone(0.5, 0.27)),
            field: pair(tone(0.1, 0.95), tone(0.5, 0.21)),
            solid: pair(tone(0.02, 1), tone(0.5, 0.21)),
            textSecondary: pair(tone(0.5, 0.42), tone(0.18, 0.8)),
            accent: pair(tone(0.9, 0.6), tone(0.55, 1)),
            fill: pair(seed, seed),
            onFill: pair(0xFFFFFF, 0xFFFFFF),
            second: pair(tone(0.8, 0.55, shift: 0.42), tone(0.5, 1, shift: 0.42)),
            outline: pair(tone(0.6, 0.5), tone(0.35, 0.9))
        ).madeReadable()
    }

    /// Adjusts only the colors that could not be read.
    func madeReadable() -> CustomTheme.Colors {
        var copy = self
        for mode in [\CustomTheme.HexPair.light, \CustomTheme.HexPair.dark] {
            let text: UInt32 = mode == \CustomTheme.HexPair.dark ? 0xFFFFFF : 0x000000
            copy.background[keyPath: mode] = ThemeContrast.readable(background[keyPath: mode], against: text)
            copy.surface[keyPath: mode] = ThemeContrast.readable(surface[keyPath: mode], against: text)
            copy.elevated[keyPath: mode] = ThemeContrast.readable(elevated[keyPath: mode], against: text)
            copy.field[keyPath: mode] = ThemeContrast.readable(field[keyPath: mode], against: text)
            copy.solid[keyPath: mode] = ThemeContrast.readable(solid[keyPath: mode], against: text)
            let back = copy.background[keyPath: mode]
            copy.textSecondary[keyPath: mode] = ThemeContrast.readable(textSecondary[keyPath: mode], against: back)
            copy.accent[keyPath: mode] = ThemeContrast.readable(accent[keyPath: mode], against: back)
            copy.onFill[keyPath: mode] = ThemeContrast.readable(onFill[keyPath: mode], against: fill[keyPath: mode])
        }
        return copy
    }

    /// True when every text can be read in both modes.
    var isReadable: Bool { self == madeReadable() }
}

/// Colors in the order of the editor.
enum ThemeColorRole: String, CaseIterable, Identifiable {
    case background, accent, fill, onFill, second, textSecondary, surface, elevated, field, solid, outline

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .background: "Fond de l'app"
        case .accent: "Accent"
        case .fill: "Boutons pleins"
        case .onFill: "Texte des boutons pleins"
        case .second: "Deuxième couleur"
        case .textSecondary: "Texte secondaire"
        case .surface: "Panneaux et lignes"
        case .elevated: "Puces et tuiles"
        case .field: "Champs de texte"
        case .solid: "Barre du mini-lecteur"
        case .outline: "Contours"
        }
    }

    var keyPath: WritableKeyPath<CustomTheme.Colors, CustomTheme.HexPair> {
        switch self {
        case .background: \.background
        case .accent: \.accent
        case .fill: \.fill
        case .onFill: \.onFill
        case .second: \.second
        case .textSecondary: \.textSecondary
        case .surface: \.surface
        case .elevated: \.elevated
        case .field: \.field
        case .solid: \.solid
        case .outline: \.outline
        }
    }
}

// MARK: - Coding

extension CustomTheme.HexPair: Codable {
    /// Short text such as "F5EBDA/1A120D", to keep QR codes easy to scan.
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let parts = try container.decode(String.self).split(separator: "/")
        guard parts.count == 2, let light = UInt32(parts[0], radix: 16), let dark = UInt32(parts[1], radix: 16) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid color")
        }
        self.init(light: light & 0xFFFFFF, dark: dark & 0xFFFFFF)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(String(light, radix: 16) + "/" + String(dark, radix: 16))
    }
}

extension CustomTheme: Codable {
    enum CodingKeys: String, CodingKey {
        case id, name, base, mode, colors
        case typeface, textWidth, headingWidth, headingWeight, uppercasesHeadings
        case corner, panelRadius, tileRadius, controlRadius, playRadius, artworkRatio
        case outlineWidth, outlineOpacity, panelOpacity, hasHardShadow, outlinesControls
        case backdrop, backdropStrength, backdropWord, stage, stageScale, scrubber, mark
    }

    /// A missing or unknown value (theme made with another version) falls back to the default one.
    /// Only the colors are required.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func value<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            (try? container.decode(T.self, forKey: key)) ?? fallback
        }
        self.init()
        colors = try container.decode(Colors.self, forKey: .colors)
        id = value(.id, id)
        name = value(.name, name)
        base = value(.base, base)
        mode = value(.mode, mode)
        typeface = value(.typeface, typeface)
        textWidth = value(.textWidth, textWidth)
        headingWidth = value(.headingWidth, headingWidth)
        headingWeight = value(.headingWeight, headingWeight)
        uppercasesHeadings = value(.uppercasesHeadings, uppercasesHeadings)
        corner = value(.corner, corner)
        panelRadius = value(.panelRadius, panelRadius)
        tileRadius = value(.tileRadius, tileRadius)
        controlRadius = value(.controlRadius, controlRadius)
        playRadius = value(.playRadius, playRadius)
        artworkRatio = value(.artworkRatio, artworkRatio)
        outlineWidth = value(.outlineWidth, outlineWidth)
        outlineOpacity = value(.outlineOpacity, outlineOpacity)
        panelOpacity = value(.panelOpacity, panelOpacity)
        hasHardShadow = value(.hasHardShadow, hasHardShadow)
        outlinesControls = value(.outlinesControls, outlinesControls)
        backdrop = value(.backdrop, backdrop)
        backdropStrength = value(.backdropStrength, backdropStrength)
        backdropWord = value(.backdropWord, backdropWord)
        stage = value(.stage, stage)
        stageScale = value(.stageScale, stageScale)
        scrubber = value(.scrubber, scrubber)
        mark = value(.mark, mark)
        self = sanitized()
    }
}
