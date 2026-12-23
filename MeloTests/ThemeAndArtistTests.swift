import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Melo

@MainActor
struct ThemeTests {
    private func freshDefaults(_ name: String) -> UserDefaults {
 let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func themeIsPersistedAndResetsOverrides() {
        let defaults = freshDefaults("melo.tests.skin")
 let settings = AppearanceSettings(defaults: defaults)
 settings.accent = .ocean
        settings.artworkCorners = .circle
 settings.apply(.poster)

 let reloaded = AppearanceSettings(defaults: defaults)
 #expect(reloaded.skin == .poster)
 #expect(reloaded.theme == .light)
        #expect(reloaded.accent == .theme)
        #expect(reloaded.artworkCorners == .theme)
    }

    @Test func overridesFromTheOldDesignAreDropped() {
        let defaults = freshDefaults("melo.tests.skin.migration")
 defaults.set("crimson", forKey: "appearance.accent")
        defaults.set("square", forKey: "appearance.artworkCorners")
 let settings = AppearanceSettings(defaults: defaults)
 #expect(settings.accent == .theme)
        #expect(settings.artworkCorners == .theme)
    }

    @Test func scrubberStaysInRange() {
        #expect(ThemeScrubber.fraction(x: -20, width: 200) == 0)
        #expect(ThemeScrubber.fraction(x: 50, width: 200) == 0.25)
 #expect(ThemeScrubber.fraction(x: 400, width: 200) == 1)
        #expect(ThemeScrubber.fraction(x: 10, width: 0) == 0)
    }

    /// WCAG contrast of the text colors, in light and dark mode.
    @Test(arguments: AppSkin.allCases) func textIsReadable(skin: AppSkin) {
        let colors = skin.colors
 for style in [UIUserInterfaceStyle.light, .dark] {
     #expect(contrast(colors.textSecondary, colors.background, style) >= 4.5)
     #expect(contrast(colors.accent, colors.background, style) >= 4.5)
            #expect(contrast(colors.onFill, colors.fill, style) >= 4.5)
        }
    }

    @Test func giantWordIsReadable() {
        #expect(GiantWord.headline(title: "Le Temps", artist: "X") == "TEMPS")
        #expect(GiantWord.headline(title: "Montagem Xonada", artist: "X") == "MONTAGEM")
        #expect(GiantWord.headline(title: "???", artist: "") == "HARDTEKK")
    }

    /// The two illustrated players must draw something, with and without a track.
    @Test func illustratedStagesRender() {
 let environment = AppEnvironment.preview()
        let track = PreviewData.tracks.first
 for view in [AnyView(MonumentStage(track: track, size: 300, isPlaying: true)),
       AnyView(MonumentStage(track: nil, size: 300, isPlaying: false)),
       AnyView(PopStarStage(url: track?.artworkURL, size: 300, isPlaying: true)),
       AnyView(PopStarStage(url: nil, size: 300, isPlaying: false))] {
     #expect(ImageRenderer(content: view.meloEnvironment(environment)).uiImage?.size.width == 300)
        }
    }

    /// Every theme needs its own icon, with a preview in the asset catalog.
    @Test(arguments: AppSkin.allCases) func themeHasItsIcon(skin: AppSkin) {
        let choice = AppIconChoice(skin: skin)
        #expect(choice.rawValue == skin.rawValue)
        #expect(UIImage(named: choice.previewName) != nil)
    }

    private func contrast(_ a: Color, _ b: Color, _ style: UIUserInterfaceStyle) -> Double {
 let first = luminance(a, style), second = luminance(b, style)
 return (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }

    private func luminance(_ color: Color, _ style: UIUserInterfaceStyle) -> Double {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getRed(&r, green: &g, blue: &b, alpha: &a)
        let linear = [r, g, b].map { value -> Double in
     let v = Double(value)
     return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
 return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }
}

@MainActor
struct ArtistTests {
    private final class Token {}

    /// Real response captured on 2026-12-22 (Daft Punk, fr/FR), shelves shortened to 3 items.
    @Test func artistPage() throws {
        let url = try #require(Bundle(for: Token.self).url(forResource: "artist", withExtension: "json"))
        let page = try InnerTubeParser.artist(from: Data(contentsOf: url), id: "UC-test")
 #expect(page.artist.name == "Daft Punk")
        #expect(page.artist.subtitle?.contains("auditeurs") == true)
        #expect(page.artist.artworkURL != nil)
        #expect(page.topTracks.count == 3)
        #expect(page.topTracks.allSatisfy { !$0.title.isEmpty && !$0.artistName.isEmpty })
 #expect(page.allTracksPlaylistID?.hasPrefix("OLAK") == true)

        let albums = try #require(page.sections.first { $0.title == "Albums" })
        #expect(albums.more?.browseID.hasPrefix("MPAD") == true)
 #expect(albums.items.allSatisfy { if case .album = $0 { true } else { false } })
 let videos = try #require(page.sections.first { $0.title == "Vidéos" })
        #expect(videos.more == nil)
 #expect(videos.items.allSatisfy { if case .track = $0 { true } else { false } })
    }

    @Test func pageLoadsFromAnID() async {
        let viewModel = ArtistViewModel(route: ArtistRoute(PreviewData.artist), source: MockMusicSource())
 await viewModel.load()
        #expect(viewModel.state == .loaded)
 #expect(viewModel.page?.sections.count == 2)
    }

    @Test func unknownNameFails() async {
 let viewModel = ArtistViewModel(route: ArtistRoute(artistID: nil, name: "Inconnu"), source: MockMusicSource())
        await viewModel.load()
 #expect(viewModel.page == nil)
        #expect(viewModel.state != .loading)
    }
}
