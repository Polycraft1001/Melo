import SwiftUI
import Testing
import UIKit
@testable import Melo

/// Renders the real UI in a window and drives it, to catch runtime crashes
/// (missing environment objects, etc.) that the compiler cannot see.
@MainActor
struct UISmokeTests {
    private func host(_ view: some View) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(rootView: view)
        window.makeKeyAndVisible()
        return window
    }

    private func spin(_ seconds: Double = 0.5) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    @Test func playingFromRootDoesNotCrash() async {
        let environment = AppEnvironment.preview()
        let window = host(RootView().meloEnvironment(environment))
        await spin()
        environment.playerViewModel.play(PreviewData.tracks)
        await spin(1)
        environment.playerViewModel.isFullPlayerPresented = true
        await spin(1)
        environment.playerViewModel.isQueuePresented = true
        await spin(1)
        #expect(environment.playerViewModel.hasTrack)
        _ = window
    }

    @Test func everyScreenRendersWithoutCrashing() async {
        let environment = AppEnvironment.preview()
        let screens: [AnyView] = [
            AnyView(NavigationStack { FavoritesView() }),
            AnyView(NavigationStack { HistoryView() }),
            AnyView(NavigationStack { RecapView() }),
            AnyView(LyricsView()),
            AnyView(QueueView()),
            AnyView(FullPlayerView()),
            AnyView(NavigationStack { LocalPlaylistView(playlist: environment.library.playlists[0]) }),
            AnyView(NavigationStack { CollectionDetailView(kind: .album(PreviewData.album), source: environment.source) }),
            AnyView(SearchView()),
            AnyView(LibraryView()),
            AnyView(ImportPlaylistView()),
            AnyView(MiniPlayerView()),
            AnyView(SettingsView()),
            AnyView(NavigationStack { AdvancedSettingsView() }),
            AnyView(ArtistSheet(route: ArtistRoute(PreviewData.artist))),
            AnyView(SkinPicker()),
            AnyView(AddToPlaylistSheet(tracks: PreviewData.tracks)),
            AnyView(NavigationStack { CustomThemesView() }),
            AnyView(ThemeEditorView(theme: CustomTheme(copying: .aurora)) { _ in }),
        ]
        for screen in screens {
            let window = host(screen.meloEnvironment(environment))
            await spin(0.4)
            _ = window
        }
        environment.appearance.endPreview()
    }

    /// First launch, with and without a playlist already imported.
    @Test func everyOnboardingStepRenders() async {
        for hasData in [false, true] {
            let environment = AppEnvironment.preview(withSampleData: hasData)
            for step in OnboardingView.Step.allCases {
                let window = host(OnboardingView(startingAt: step) { _ in }.meloEnvironment(environment))
                await spin(0.3)
                _ = window
            }
        }
    }

    /// Every drawing of the editor, including those no original theme uses.
    @Test func everyThemePartRenders() {
        let environment = AppEnvironment.preview()
        defer { environment.appearance.endPreview() }
        func draw(_ theme: CustomTheme) {
            environment.appearance.preview(theme)
            let view = VStack {
                PlayerStage(size: 200)
                ThemeScrubber(sampleProgress: 0.5)
                ThemeMark().frame(width: 6, height: 14)
            }
            .frame(width: 300, height: 400)
            .background { ThemeBackground() }
            .meloEnvironment(environment)
            #expect(ImageRenderer(content: view).uiImage != nil)
        }
        var theme = CustomTheme()
        for backdrop in ThemeBackdropKind.allCases { theme.backdrop = backdrop; draw(theme) }
        for stage in ThemeStageKind.allCases { theme.stage = stage; draw(theme) }
        for scrubber in ThemeScrubberKind.allCases { theme.scrubber = scrubber; draw(theme) }
        for mark in ThemeMarkKind.allCases { theme.mark = mark; draw(theme) }
    }
}
