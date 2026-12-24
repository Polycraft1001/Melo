import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Melo

@MainActor
struct SignatureThemeTests {
    @Test func thereAreTenDifferentThemes() {
        #expect(SignatureThemes.all.count == 10)
        #expect(Set(SignatureThemes.all.map(\.id)).count == 10)
        #expect(Set(SignatureThemes.all.map(\.name)).count == 10)
    }

    @Test(arguments: SignatureArt.allCases) func themeIsComplete(art: SignatureArt) throws {
        let theme = SignatureThemes.theme(art)
        #expect(theme.stage.signature == art && theme.backdrop.signature == art)
        #expect(theme.colors.isReadable)
        // Sharing keeps the drawings.
        let received = try ThemeSharing.theme(from: ThemeSharing.link(for: theme))
        #expect(received.stage == theme.stage && received.colors == theme.colors)
    }

    /// Remembered at the next launch, without filling "Mes thèmes".
    @Test func signatureThemeIsKeptButNotSaved() {
        let defaults = UserDefaults(suiteName: "melo.test.\(UUID())")!
        let settings = AppearanceSettings(defaults: defaults)
        defer { settings.apply(.vinyl) }
        let theme = SignatureThemes.theme(.manga)
        settings.apply(theme)
        #expect(settings.customThemes.isEmpty && settings.theme == .light)
        #expect(AppearanceSettings(defaults: defaults).customTheme == theme)

        let copy = theme.duplicated()
        settings.save(copy)
        #expect(settings.customThemes == [copy] && !SignatureThemes.contains(copy))
    }

    @Test(arguments: SignatureArt.allCases) func scenesRender(art: SignatureArt) {
        let environment = AppEnvironment.preview()
        defer { environment.appearance.endPreview() }
        environment.appearance.preview(SignatureThemes.theme(art))
        let views = [AnyView(SignatureStage(art: art, track: PreviewData.tracks.first, size: 300, isPlaying: true)),
                     AnyView(SignatureStage(art: art, track: nil, size: 300, isPlaying: false)),
                     AnyView(ThemeEmblem(size: 300)),
                     AnyView(ThemeBackground().frame(width: 300, height: 600))]
        for view in views {
            #expect(ImageRenderer(content: view.meloEnvironment(environment)).uiImage?.size.width == 300)
        }
    }
}
