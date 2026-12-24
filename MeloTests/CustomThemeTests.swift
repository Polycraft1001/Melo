import Foundation
import SwiftUI
import Testing
@testable import Melo

@MainActor
struct CustomThemeTests {
    private func freshSettings() -> (AppearanceSettings, UserDefaults) {
        let defaults = UserDefaults(suiteName: "melo.test.\(UUID())")!
        return (AppearanceSettings(defaults: defaults), defaults)
    }

    private func hex(_ color: Color, _ style: UIUserInterfaceStyle) -> UInt32 {
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).hexValue
    }

    /// The original themes must stay exactly as they are described in `AppSkin`.
    @Test(arguments: AppSkin.allCases) func originalThemesAreUntouched(skin: AppSkin) {
        let look = ThemeLook.original(skin)
        #expect(look.builtIn == skin && look.base == skin)
        for style in [UIUserInterfaceStyle.light, .dark] {
     #expect(hex(look.colors.background, style) == hex(skin.colors.background, style))
     #expect(hex(look.colors.accent, style) == hex(skin.colors.accent, style))
     #expect(hex(look.colors.fill, style) == hex(skin.colors.fill, style))
        }
        #expect(look.panelShape.size == skin.panelShape.size && look.panelShape.corner == skin.panelShape.corner)
        #expect(look.tileShape.size == skin.tileShape.size)
 #expect(look.controlShape.size == skin.controlShape.size)
        #expect(look.playShape.size == skin.playShape.size)
        #expect(look.artworkShape(for: 300).size == skin.artworkShape(for: 300).size)
        #expect(look.outlineWidth == skin.outlineWidth)
        #expect(look.fontDesign == skin.fontDesign && look.fontWidth == skin.fontWidth)
        #expect(look.headingWeight == skin.headingWeight && look.headingWidth == skin.headingWidth)
 #expect(look.backdropStrength == 1 && look.stageScale == 1)
    }

    @Test func customThemeIsKeptAndLeavesTheOriginalAlone() {
 let (settings, defaults) = freshSettings()
        defer { settings.apply(.vinyl) }
        var theme = CustomTheme(copying: .poster)
        theme.name = "Fluo"
        theme.panelRadius = 30
        settings.apply(theme)
        #expect(Theme.skin.builtIn == nil && Theme.skin.panelShape.size == 30)

 let reloaded = AppearanceSettings(defaults: defaults)
 #expect(reloaded.customTheme == theme && reloaded.customThemes == [theme])

        settings.apply(.poster)
 #expect(settings.customTheme == nil && settings.customThemes == [theme])
        #expect(Theme.skin.builtIn == .poster && Theme.skin.panelShape.size == 0)
    }

    @Test func deletingTheThemeInUseGoesBackToItsOriginal() {
        let (settings, _) = freshSettings()
        defer { settings.apply(.vinyl) }
        let theme = CustomTheme(copying: .disco)
        settings.apply(theme)
        settings.delete(theme)
        #expect(settings.customThemes.isEmpty && settings.customTheme == nil)
        #expect(settings.skin == .disco && Theme.skin.builtIn == .disco)
    }

    @Test func previewIsNotSaved() {
 let (settings, _) = freshSettings()
        defer { settings.apply(.vinyl) }
        settings.preview(CustomTheme(copying: .lofi))
        #expect(Theme.skin.builtIn == nil)
        settings.endPreview()
 #expect(Theme.skin.builtIn == .vinyl && settings.customThemes.isEmpty)
    }

    @Test(arguments: AppSkin.allCases) func linkAndFileKeepEverything(skin: AppSkin) throws {
        let theme = CustomTheme(copying: skin)
 let fromLink = try ThemeSharing.theme(from: ThemeSharing.link(for: theme))
 let fromFile = try ThemeSharing.theme(from: ThemeSharing.data(for: theme))
 for received in [fromLink, fromFile] {
     #expect(received.id != theme.id)
     var same = received
            same.id = theme.id
     #expect(same == theme)
 }
        #expect(ThemeSharing.qrCode(for: theme) != nil)
    }

    @Test func damagedContentIsRefused() throws {
        #expect(throws: ThemeSharing.SharingError.self) { try ThemeSharing.theme(from: Data("{}".utf8)) }
        let link = try #require(URL(string: "melo://theme?d=AAAA"))
 #expect(throws: ThemeSharing.SharingError.self) { try ThemeSharing.theme(from: link) }
        let other = try #require(URL(string: "https://example.com/theme?d=AAAA"))
        #expect(!ThemeSharing.isThemeLink(other))
    }

    @Test func receivedValuesStayInRange() {
 var theme = CustomTheme()
 theme.name = "   "
        theme.panelRadius = 9_000
        theme.stageScale = -3
        theme.outlineWidth = .nan
        theme.backdropWord = "un mot beaucoup trop long"
        let safe = theme.sanitized()
        #expect(!safe.name.isEmpty)
 #expect(safe.panelRadius == 40 && safe.stageScale == 0.6 && safe.outlineWidth == 0)
        #expect(safe.backdropWord.count <= CustomTheme.wordLimit)
    }

    @Test(arguments: [0x7C5CFF, 0xFFFFFF, 0x000000, 0xFFFF00, 0x0A3D2E, 0x808080] as [UInt32])
    func generatedPalettesAreReadable(seed: UInt32) {
        let colors = CustomTheme.Colors.generated(from: seed)
        #expect(colors.isReadable)
        #expect(ThemeContrast.ratio(colors.onFill.dark, colors.fill.dark) >= ThemeContrast.minimum)
        #expect(ThemeContrast.ratio(colors.accent.light, colors.background.light) >= ThemeContrast.minimum)
    }
}
