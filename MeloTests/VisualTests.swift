import SwiftUI
import Testing
import UIKit
@testable import Melo

struct DropDetectorTests {
    /// Runs the detector at 30 images per second and returns every burst.
    private func run(_ detector: inout DropDetector, bass: Double, seconds: Double, from start: Double) -> [Double] {
        (0..<Int(seconds * 30)).map {
            detector.burst(bass: bass, at: Date(timeIntervalSince1970: start + Double($0) / 30))
        }
    }

    @Test func aDropBurstsOnceThenFades() {
        var detector = DropDetector()
        #expect(run(&detector, bass: 0.2, seconds: 5, from: 0).allSatisfy { $0 == 0 })
        let drop = run(&detector, bass: 0.9, seconds: 4, from: 5)
        #expect((drop.max() ?? 0) > 0.9)
        #expect(drop.last == 0)
    }

    /// Fast flashes are dangerous: two bursts must stay far apart.
    @Test func burstsStayFarApart() {
        var detector = DropDetector()
        var starts: [Double] = []
        var previous = 0.0
        for step in 0..<(30 * 60) {
            let time = Double(step) / 30
            let bass = Int(time * 2).isMultiple(of: 2) ? 1.0 : 0
            let burst = detector.burst(bass: bass, at: Date(timeIntervalSince1970: time))
            if burst > previous { starts.append(time) }
            previous = burst
        }
        for (first, second) in zip(starts, starts.dropFirst()) { #expect(second - first >= DropDetector.rest - 0.1) }
    }
}

struct LyricsLookTests {
    @Test func wordsLightUpOneByOne() {
        #expect(LyricsLook.litWords(count: 0, progress: 0.5) == 0)
        #expect(LyricsLook.litWords(count: 4, progress: 0) == 1)
        #expect(LyricsLook.litWords(count: 4, progress: 0.5) == 3)
        #expect(LyricsLook.litWords(count: 4, progress: 1) == 4)
    }

    @Test func hardtekkAndArcadeHaveTheirOwnLook() {
        #expect(LyricsLook(ThemeStageKind(.hardtekk)) == .giant)
        #expect(LyricsLook(ThemeStageKind(.arcade)) == .neon)
        #expect(LyricsLook(ThemeStageKind(.poster)) == .paper)
    }
}

@MainActor
struct VisualScreensTests {
    private func show(_ view: some View, in environment: AppEnvironment) async {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(rootView: view.meloEnvironment(environment))
        window.makeKeyAndVisible()
        try? await Task.sleep(for: .milliseconds(250))
        #expect(window.rootViewController?.view != nil)
    }

    /// Every layout, including with custom themes.
    @Test func everyStageHasItsScreens() async {
        let environment = AppEnvironment.preview()
        defer { environment.appearance.endPreview() }
        let lines = (0..<8).map { Lyrics.Line(time: Double($0) * 3, text: "Une ligne de texte") }
        var theme = CustomTheme()
        for stage in ThemeStageKind.allCases {
            theme.stage = stage
            environment.appearance.preview(theme)
            await show(ScrollView {
                CollectionCover(title: "Titre") { ArtworkView(url: nil, size: 230) }
                MiniArtwork(url: nil, size: 44, isPlaying: true)
                ThemedRecentShelf(tracks: PreviewData.tracks)
            }, in: environment)
            await show(SyncedLyricsList(lines: lines, textScale: 1), in: environment)
        }
    }

    @Test func everyMiniProgressIsDrawn() {
        let environment = AppEnvironment.preview()
        defer { environment.appearance.endPreview() }
        var theme = CustomTheme()
        for scrubber in ThemeScrubberKind.allCases {
            theme.scrubber = scrubber
            environment.appearance.preview(theme)
            #expect(ImageRenderer(content: MiniProgressBar(progress: 0.4).frame(width: 300)).uiImage != nil)
        }
    }

    @Test func raveModeRenders() async {
        let environment = AppEnvironment.preview()
        environment.playerViewModel.play(PreviewData.tracks)
        await show(RaveView(), in: environment)
        environment.player.stop()
    }

    @Test func newTextsAreTranslated() throws {
        let path = try #require(Bundle.main.path(forResource: "en", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        #expect(bundle.localizedString(forKey: "Mode rave", value: nil, table: "Visuals") == "Rave mode")
    }
}
