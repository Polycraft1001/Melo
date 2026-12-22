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
     AnyView(ArtistSheet(route: ArtistRoute(PreviewData.artist))),
     AnyView(SkinPicker()),
     AnyView(AddToPlaylistSheet(tracks: PreviewData.tracks)),
 ]
 for screen in screens {
     let window = host(screen.meloEnvironment(environment))
     await spin(0.4)
     _ = window
 }
    }
}
