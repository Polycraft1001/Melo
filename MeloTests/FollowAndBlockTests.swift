import Foundation
import Testing
@testable import Melo

@MainActor
struct FollowAndBlockTests {
    private func makeDefaults() -> UserDefaults { UserDefaults(suiteName: "melo.test.\(UUID())")! }

    @Test func blockedTracksAndArtistsArePersisted() {
        let defaults = makeDefaults()
        let list = RecommendationBlocklist(defaults: defaults)
        list.block(PreviewData.tracks[0])
        list.blockArtist(of: PreviewData.tracks[1])

        let reloaded = RecommendationBlocklist(defaults: defaults)
        #expect(!reloaded.allows(PreviewData.tracks[0]))
        #expect(!reloaded.allows(PreviewData.tracks[1]))
        #expect(reloaded.allows(PreviewData.tracks[3]))
        reloaded.clear()
        #expect(reloaded.allows(PreviewData.tracks[0]))
    }

    @Test func onlyReleasesFoundAfterFollowingAreNew() async {
        var page = PreviewData.artistPage
        page.sections = []
        let store = FollowedArtists(defaults: makeDefaults())
        // The mock returns a page with one album, unknown when following.
        store.toggle(page)
        await store.refresh(source: MockMusicSource())
        #expect(store.releases.map(\.id) == [PreviewData.album.id])
        await store.refresh(source: MockMusicSource(), force: true)
        #expect(store.releases.count == 1)
        store.toggle(page)
        #expect(store.entries.isEmpty && store.releases.isEmpty)
    }

    @Test func followingKeepsExistingReleasesQuiet() async {
        let store = FollowedArtists(defaults: makeDefaults())
        store.toggle(PreviewData.artistPage)
        await store.refresh(source: MockMusicSource())
        #expect(store.releases.isEmpty)
    }

    @Test func lyricsExtractStaysShortAndConsecutive() {
        #expect(LyricsShareSheet.selecting(2, in: nil) == 2...2)
        #expect(LyricsShareSheet.selecting(5, in: 2...2) == 2...5)
        #expect(LyricsShareSheet.selecting(6, in: 2...3) == 6...6)
        #expect(LyricsShareSheet.selecting(2, in: 2...2) == nil)
    }

    @Test func offlineLyricsFollowTheDownloads() async {
        let store = OfflineLyrics(directory: FileManager.default.temporaryDirectory.appending(path: "lyrics-\(UUID())"))
        let lyrics = Lyrics(synced: [.init(time: 1, text: "Bonjour")], plain: nil)
        await store.save(lyrics, for: "a")
        #expect(await store.lyrics(for: "a") == lyrics)
        await store.sync(downloadedIDs: [], tracks: [])
        #expect(await store.lyrics(for: "a") == nil)
    }
}
