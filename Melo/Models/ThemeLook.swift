import SwiftUI
import Observation

/// Everything the views need to draw a theme, whether it is an original one or a custom one.
/// For an original theme, every value comes straight from `AppSkin`.
struct ThemeLook {
    /// `nil` for a custom theme.
    let builtIn: AppSkin?
    /// Original theme that gives the emblem.
    let base: AppSkin
    let colors: ThemeColors

    let fontDesign: Font.Design
    let fontWidth: Font.Width
    let headingWidth: Font.Width
    let headingWeight: Font.Weight
    let uppercasesHeadings: Bool
    /// Type of the navigation bar of a custom theme (drawn by UIKit).
    let barType: (face: ThemeTypeface, width: ThemeTypeWidth, weight: ThemeTypeWeight)?

    let panelShape: ThemedShape
    let tileShape: ThemedShape
    let controlShape: ThemedShape
    let playShape: ThemedShape
    let artworkCorner: ThemeCornerKind
    let artworkRatio: Double
    let outlineWidth: CGFloat
    /// Offset ink shadow under the panels.
    let hasHardShadow: Bool
    let outlinesControls: Bool
    let outlinesPlayButton: Bool

    let backdrop: ThemeBackdropKind
    let backdropStrength: Double
    let backdropWord: String
    let stage: ThemeStageKind
    let stageScale: CGFloat
    let scrubber: ThemeScrubberKind
    let mark: ThemeMarkKind

    func artworkShape(for size: CGFloat) -> ThemedShape {
        if let builtIn { return builtIn.artworkShape(for: size) }
        return artworkCorner.shape(Double(size) * artworkRatio)
    }

    static func == (look: ThemeLook, skin: AppSkin) -> Bool { look.builtIn == skin }

    private static let originals = Dictionary(uniqueKeysWithValues: AppSkin.allCases.map { ($0, ThemeLook($0)) })

    static func original(_ skin: AppSkin) -> ThemeLook { originals[skin] ?? ThemeLook(skin) }

    private init(_ skin: AppSkin) {
        builtIn = skin
        base = skin
        colors = skin.colors
        fontDesign = skin.fontDesign
        fontWidth = skin.fontWidth
        headingWidth = skin.headingWidth
        headingWeight = skin.headingWeight
        uppercasesHeadings = skin.uppercasesHeadings
        barType = nil
        panelShape = skin.panelShape
        tileShape = skin.tileShape
        controlShape = skin.controlShape
        playShape = skin.playShape
        artworkCorner = .rounded
        artworkRatio = 0
        outlineWidth = skin.outlineWidth
        hasHardShadow = skin == .poster
        outlinesControls = [.poster, .arcade, .hardtekk].contains(skin)
        outlinesPlayButton = skin == .poster
        backdrop = ThemeBackdropKind(skin)
        backdropStrength = 1
        backdropWord = "HARDTEKK"
        stage = ThemeStageKind(skin)
        stageScale = 1
        scrubber = ThemeScrubberKind(skin)
        mark = ThemeMarkKind(skin)
    }

    init(_ theme: CustomTheme) {
        func color(_ pair: CustomTheme.HexPair, opacity: Double = 1) -> Color {
            Color(light: pair.light, dark: pair.dark, opacity: CGFloat(opacity))
        }
        let source = theme.colors
        builtIn = nil
        base = theme.base
        colors = ThemeColors(
            background: color(source.background),
            surface: color(source.surface, opacity: theme.panelOpacity),
            elevated: color(source.elevated, opacity: theme.panelOpacity),
            field: color(source.field, opacity: theme.panelOpacity),
            solid: color(source.solid),
            textSecondary: color(source.textSecondary),
            accent: color(source.accent),
            fill: color(source.fill),
            onFill: color(source.onFill),
            second: color(source.second),
            outline: color(source.outline, opacity: theme.outlineOpacity))
        fontDesign = theme.typeface.design
        fontWidth = theme.textWidth.width
        headingWidth = theme.headingWidth.width
        headingWeight = theme.headingWeight.weight
        uppercasesHeadings = theme.uppercasesHeadings
        barType = (theme.typeface, theme.headingWidth, theme.headingWeight)
        panelShape = theme.corner.shape(theme.panelRadius)
        tileShape = theme.corner.shape(theme.tileRadius)
        controlShape = theme.corner.shape(theme.controlRadius)
        playShape = theme.corner.shape(theme.playRadius)
        artworkCorner = theme.corner
        artworkRatio = theme.artworkRatio
        outlineWidth = CGFloat(theme.outlineWidth)
        hasHardShadow = theme.hasHardShadow
        outlinesControls = theme.outlinesControls
        outlinesPlayButton = theme.outlinesControls
        backdrop = theme.backdrop
        backdropStrength = theme.backdropStrength
        backdropWord = theme.backdropWord
        stage = theme.stage
        stageScale = CGFloat(theme.stageScale)
        scrubber = theme.scrubber
        mark = theme.mark
    }
}

/// Custom look shown instead of the original theme: the one in use, or the draft of the editor.
/// Observable like `ThemeStore`, and also written on the main thread only.
@Observable
final class CustomLookStore: @unchecked Sendable {
    static let shared = CustomLookStore()
    var look: ThemeLook?
}
