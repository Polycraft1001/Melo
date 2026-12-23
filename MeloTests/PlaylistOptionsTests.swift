import Foundation
import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Melo

@MainActor
struct PlaylistOptionsTests {
    private func makeLibrary() throws -> LibraryRepository {
        LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
    }

    @Test func foldersExistWhileTheyAreUsed() throws {
        let library = try makeLibrary()
        let playlist = library.createPlaylist(named: "Route")
        library.move(playlist, toFolder: "  Voyage ")
        #expect(library.folders == ["Voyage"])
        library.move(playlist, toFolder: nil)
        #expect(library.folders.isEmpty)
    }

    @Test func optionsAreInTheBackup() throws {
        let source = try makeLibrary()
        let playlist = source.createPlaylist(named: "Route", tracks: PreviewData.tracks)
        source.setDetails("Pour la voiture", coverData: Data([1, 2]), of: playlist)
        source.move(playlist, toFolder: "Voyage")
        source.setAutoDownload(true, of: playlist)
        let backup = try MeloBackup.decode(JSONEncoder().encode(source.makeBackup()))

        let target = try makeLibrary()
        try target.restore(backup)
        let restored = try #require(target.playlists.first)
        #expect(restored.details == "Pour la voiture")
        #expect(restored.coverData == Data([1, 2]))
        #expect(restored.folder == "Voyage")
        #expect(restored.autoDownload)
    }

    @Test func smartPlaylistsFollowTheLibrary() throws {
        let library = try makeLibrary()
        let tracks = PreviewData.tracks
        let now = Date.now
        library.createPlaylist(named: "A", tracks: tracks)
        library.setFavorite(tracks[2], true)
        library.recordPlay(tracks[0], at: now.addingTimeInterval(-3000))
        library.recordPlay(tracks[1], at: now.addingTimeInterval(-2000))
        library.recordPlay(tracks[0], at: now.addingTimeInterval(-1000))

        #expect(SmartPlaylist.mostPlayed.tracks(in: library).map(\.id) == [tracks[0].id, tracks[1].id])
        #expect(SmartPlaylist.neverPlayed.tracks(in: library).map(\.id) == [tracks[2].id, tracks[3].id])
        #expect(SmartPlaylist.likedThisMonth.tracks(in: library).map(\.id) == [tracks[2].id])
    }

    @Test func newScreensRender() async {
        let environment = AppEnvironment.preview()
        let screens: [AnyView] = [
            AnyView(NavigationStack { SmartPlaylistView(playlist: .mostPlayed) }),
            AnyView(NavigationStack { SmartPlaylistsView() }),
            AnyView(NavigationStack { LocalFilesView() }),
            AnyView(PlaylistEditSheet(playlist: environment.library.playlists[0])),
            AnyView(TrackSelectionSheet(tracks: PreviewData.tracks, removalLabel: "Retirer") { _ in }),
            AnyView(LyricsShareSheet(track: PreviewData.track, lines: ["Un", "Deux"])),
        ]
        for screen in screens {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            window.rootViewController = UIHostingController(rootView: screen.meloEnvironment(environment))
            window.makeKeyAndVisible()
            try? await Task.sleep(for: .seconds(0.4))
        }
    }
}
