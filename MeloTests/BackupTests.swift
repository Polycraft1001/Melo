import Foundation
import SwiftData
import Testing
@testable import Melo

@MainActor
struct BackupTests {
    private func makeLibrary() throws -> LibraryRepository {
        LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
    }

    @Test func backupRestoresEverythingOnce() throws {
        let defaults = UserDefaults(suiteName: "melo.test.\(UUID())")!
        defaults.set(7.0, forKey: "playback.fadeDuration")
        let tracks = PreviewData.tracks
        let source = try makeLibrary()
        source.setFavorite(tracks[0], true)
        let playlist = source.createPlaylist(named: "Route", tracks: tracks)
        source.togglePin(playlist)
        source.recordPlay(tracks[1], at: Date(timeIntervalSince1970: 1_000_000.25))

        let data = try JSONEncoder().encode(source.makeBackup(settings: defaults))
        let backup = try MeloBackup.decode(data)

        let target = try makeLibrary()
        #expect(try target.restore(backup) == .init(favorites: 1, playlists: 1, plays: 1))
        #expect(target.isFavorite(tracks[0].id))
        #expect(target.playlists.first?.isPinned == true)
        #expect(target.playlists.first?.tracks.map(\.id) == tracks.map(\.id))
        // A second restore adds nothing.
        #expect(try target.restore(backup) == .init())
        #expect(target.playlists.first?.trackCount == tracks.count)

        let restored = UserDefaults(suiteName: "melo.test.\(UUID())")!
        backup.applySettings(to: restored)
        #expect(restored.double(forKey: "playback.fadeDuration") == 7)
    }

    @Test func pinnedPlaylistsComeFirst() throws {
        let library = try makeLibrary()
        library.createPlaylist(named: "A")
        let last = library.createPlaylist(named: "Z")
        #expect(LibraryOrder.name.arrange(library.playlists).map(\.name) == ["A", "Z"])
        library.togglePin(last)
        #expect(LibraryOrder.name.arrange(library.playlists).map(\.name) == ["Z", "A"])
    }
}
