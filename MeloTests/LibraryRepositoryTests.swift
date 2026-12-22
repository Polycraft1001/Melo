import Foundation
import SwiftData
import Testing
@testable import Melo

@MainActor
struct LibraryRepositoryTests {
    let repository: LibraryRepository
    let tracks = PreviewData.tracks

    init() throws {
        repository = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
    }

    @Test func favoritesToggle() {
 repository.toggleFavorite(tracks[0])
 repository.toggleFavorite(tracks[1])
 #expect(repository.favorites.map(\.trackID) == ["preview-2", "preview-1"]) // newest first
 #expect(repository.isFavorite("preview-1"))
        repository.toggleFavorite(tracks[0])
 #expect(!repository.isFavorite("preview-1"))
 #expect(repository.favorites.count == 1)
    }

    @Test func favoriteIsNotDuplicated() {
 repository.setFavorite(tracks[0], true)
 repository.setFavorite(tracks[0], true)
 #expect(repository.favorites.count == 1)
    }

    @Test func playlistLifecycle() throws {
        let playlist = repository.createPlaylist(named: "  Soirée  ", tracks: Array(tracks.prefix(3)))
 #expect(playlist.name == "Soirée")
 #expect(playlist.tracks.map(\.id) == ["preview-1", "preview-2", "preview-3"])

 repository.moveEntries(in: playlist, fromOffsets: [2], toOffset: 0)
 #expect(playlist.tracks.map(\.id) == ["preview-3", "preview-1", "preview-2"])

 repository.removeEntries([playlist.sortedEntries[1]], from: playlist)
        #expect(playlist.tracks.map(\.id) == ["preview-3", "preview-2"])
 #expect(playlist.sortedEntries.map(\.position) == [0, 1])

 repository.add([tracks[0]], to: playlist)
 #expect(playlist.tracks.last?.id == "preview-1")

 repository.renamePlaylist(playlist, to: "   ")
 #expect(playlist.name == "Nouvelle playlist")

        repository.deletePlaylist(playlist)
 #expect(repository.playlists.isEmpty)
        #expect(try repository.context.fetchCount(FetchDescriptor<PlaylistEntry>()) == 0)
    }

    @Test func historyIsDedupedAndOrdered() {
        let start = Date(timeIntervalSince1970: 1_000_000)
 repository.recordPlay(tracks[0], at: start)
 repository.recordPlay(tracks[0], at: start.addingTimeInterval(30)) // replay too soon: ignored
        repository.recordPlay(tracks[1], at: start.addingTimeInterval(60))
        repository.recordPlay(tracks[0], at: start.addingTimeInterval(400))
 #expect(repository.history.map(\.trackID) == ["preview-1", "preview-2", "preview-1"])

 repository.clearHistory()
 #expect(repository.history.isEmpty)
    }

    @Test func historyIsPrunedToStorageLimit() throws {
 // Small limit: the real one (20 000) would make this test take minutes.
        let limit = LibraryRepository.historyDisplayLimit + 50
 let repository = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)),
historyStorageLimit: limit)
 let start = Date(timeIntervalSince1970: 1_000_000)
        for index in 0...limit {
     repository.recordPlay(tracks[index % 2], at: start.addingTimeInterval(Double(index) * 120))
 }
        #expect(try repository.context.fetchCount(FetchDescriptor<HistoryEntry>()) == limit)
 #expect(repository.history.count == LibraryRepository.historyDisplayLimit)
    }

    @Test func storedTrackRoundTrip() {
        let track = tracks[2]
 #expect(FavoriteTrack(track: track).track == track)
 #expect(PlaylistEntry(track: track, position: 0).track == track)
 #expect(HistoryEntry(track: track).track == track)
    }
}

@MainActor
struct AppearanceSettingsTests {
    @Test func persistsAndResets() throws {
        let suite = "melo.tests.\(UUID().uuidString)"
 let defaults = try #require(UserDefaults(suiteName: suite))
 defer { defaults.removePersistentDomain(forName: suite) }

        let settings = AppearanceSettings(defaults: defaults)
        settings.theme = .dark
        settings.accent = .mint
 settings.listDensity = .compact

        let reloaded = AppearanceSettings(defaults: defaults)
 #expect(reloaded.theme == .dark)
        #expect(reloaded.accent == .mint)
 #expect(reloaded.listDensity == .compact)

 reloaded.reset()
 #expect(AppearanceSettings(defaults: defaults).accent == .crimson)
    }

    @Test func artworkAccentFallsBack() {
 let settings = AppearanceSettings(defaults: UserDefaults(suiteName: "melo.tests.fallback")!)
        settings.accent = .artwork
 settings.artworkColor = nil
 #expect(settings.resolvedAccent == AccentChoice.defaultColor)
        settings.accent = .ocean
        #expect(settings.resolvedAccent == AccentChoice.ocean.color)
    }
}
