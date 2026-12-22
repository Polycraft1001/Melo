import Foundation
import SwiftData
import Testing
@testable import Melo

struct MatchCacheTests {
    private let daftPunk = Track(id: "yt1", title: "One More Time", artistName: "Daft Punk", duration: 320)

    @Test func keyIgnoresCaseAccentsAndNoise() {
        let a = ImportedTrack(title: "One More Time - Remastered 2021", artist: "DAFT PUNK")
        let b = ImportedTrack(title: "one more time", artist: "Daft Punk")
        #expect(MatchCache.key(for: a) == MatchCache.key(for: b))
    }

    @Test func persistsToDiskAndReloads() async throws {
 let url = FileManager.default.temporaryDirectory.appendingPathComponent("match-cache-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let cache = MatchCache(fileURL: url)
 await cache.store(daftPunk, score: 0.9, for: ImportedTrack(title: "One More Time", artist: "Daft Punk"))
        await cache.persist()
        let reloaded = MatchCache(fileURL: url)
        let hit = await reloaded.lookup(ImportedTrack(title: "One more time", artist: "daft punk"))
        #expect(hit?.track.id == "yt1")
        #expect(hit?.score == 0.9)
    }

    @Test func oldestEntriesAreDroppedOverTheLimit() async {
        let cache = MatchCache(fileURL: nil, limit: 2)
        let start = Date(timeIntervalSince1970: 0)
 for i in 0..<3 {
     await cache.store(daftPunk, score: 1, for: ImportedTrack(title: "T\(i)", artist: "A"), at: start.addingTimeInterval(Double(i)))
        }
        #expect(await cache.count == 2)
 #expect(await cache.lookup(ImportedTrack(title: "T0", artist: "A")) == nil)
    }

    @Test func importerReusesTheCacheWithoutSearching() async {
        let cache = MatchCache(fileURL: nil)
 // No artist: the mock finds the title alone (it matches the whole query inside one field).
 let wanted = ImportedTrack(title: "One More Time", artist: "", duration: 320)
 // First import: found by search, confident, stored.
 let first = await PlaylistImporter(source: MockMusicSource(tracks: [daftPunk]), cache: cache).match(wanted)
        #expect(first.track?.id == "yt1" && !first.fromCache)
 // Second import with a source that finds nothing: the cache answers.
        let second = await PlaylistImporter(source: MockMusicSource(tracks: []), cache: cache).match(wanted)
 #expect(second.track?.id == "yt1" && second.fromCache)
    }

    @Test func unsureMatchesAreNotCached() async {
        let cache = MatchCache(fileURL: nil)
        let other = Track(id: "x", title: "One More Time (Cover)", artistName: "Someone", duration: 200)
        _ = await PlaylistImporter(source: MockMusicSource(tracks: [other]), cache: cache)
     .match(ImportedTrack(title: "One More Time", artist: "Daft Punk", duration: 320))
 #expect(await cache.count == 0)
    }

    @MainActor @Test func savedPlaylistRemembersItsLinkForSync() async throws {
        let library = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
        let link = "https://www.deezer.com/fr/playlist/908622995"
        let playlist = library.createPlaylist(named: "Deezer", tracks: [daftPunk])
        library.setSourceLink(link, of: playlist)
 let sync = ImportViewModel(source: MockMusicSource(tracks: []), library: library, syncing: playlist)
        #expect(sync.isSyncing)
        #expect(sync.input == link)
        #expect(sync.targetPlaylistID == playlist.playlistID)
    }

    @Test func notificationSummary() {
        #expect(ImportBackgroundRunner.summary(name: "Mix", found: 8, total: 10).contains("8 titres trouvés sur 10"))
    }
}
