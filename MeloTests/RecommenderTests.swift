import Foundation
import SwiftData
import Testing
@testable import Melo

@MainActor
struct RecommenderTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func track(_ id: String, _ artist: String, title: String? = nil) -> Track {
        Track(id: id, title: title ?? "Titre \(id)", artistName: artist)
    }

    private func play(_ track: Track, daysAgo: Double) -> Recommender.Play {
        Recommender.Play(track: track, date: now.addingTimeInterval(-daysAgo * 86_400))
    }

    private func radio(_ seed: Track, score: Double = 1, _ tracks: [Track]) -> Recommender.Radio {
 Recommender.Radio(seed: Recommender.Seed(track: seed, score: score), tracks: tracks)
    }

    @Test func recentPlaysWeighMoreThanOldOnes() {
 let old = track("old", "Stromae"), new = track("new", "Angèle")
        let plays = [play(new, daysAgo: 0), play(old, daysAgo: 60), play(old, daysAgo: 61), play(old, daysAgo: 62)]
        let seeds = Recommender.seeds(plays: plays, favorites: [], playlistTracks: [], now: now)
        #expect(seeds.map(\.track.id) == ["new", "old"])
    }

    @Test func seedsPreferLikesAndKeepOnePerArtist() {
        let a = track("a", "Angèle"), b = track("b", "Angèle, Damso"), c = track("c", "Justice")
        let seeds = Recommender.seeds(plays: [play(a, daysAgo: 0), play(c, daysAgo: 0)], favorites: [b],
          playlistTracks: [], now: now)
        #expect(seeds.map(\.track.id) == ["b", "c"])
    }

    @Test func knownSongsAreNeverSuggested() {
 let seed = track("seed", "Justice")
 let known = [seed, track("k", "Air", title: "La femme d'argent")]
        let result = Recommender.rank([radio(seed, [seed, track("other-id", "Air", title: "La Femme d'argent"),
          track("fresh", "Air")])], known: known)
        #expect(result.map(\.id) == ["fresh"])
        #expect(result.first?.reason == "Justice")
    }

    @Test func tracksFoundInSeveralRadiosComeFirst() {
        let a = track("a", "A1"), b = track("b", "B1"), shared = track("shared", "C1")
 let result = Recommender.rank([radio(a, [track("x", "X1"), shared]), radio(b, [track("y", "Y1"), shared])],
   known: [a, b])
        #expect(result.first?.id == "shared")
    }

    @Test func artistsAreLimited() {
        let seed = track("seed", "Justice")
        let result = Recommender.rank([radio(seed, (0..<6).map { track("t\($0)", "Air") })], known: [seed])
        #expect(result.count == 2)
        #expect(Recommender.newArtists(in: result, known: [seed]).count == 1)
 #expect(Recommender.newArtists(in: result, known: [track("z", "Air")]).isEmpty)
    }

    @Test func homeLoadsRecommendations() async throws {
        let library = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
        let seed = track("seed", "Justice")
        library.recordPlay(seed, at: .now)
        let source = MockMusicSource(tracks: [seed] + (0..<8).map { track("t\($0)", "Artiste \($0)") })
        let home = HomeViewModel(library: library, source: source)
        await home.loadRecommendations()
        #expect(home.forYou.count == 8)
        #expect(home.mixes.first?.tracks.first == seed)
        #expect(home.newArtists.count == 8)
        #expect(!home.isLoadingRecommendations && !home.recommendationsFailed)
    }

    @Test func homeReportsFailure() async throws {
 let library = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
        library.recordPlay(track("seed", "Justice"), at: .now)
        let home = HomeViewModel(library: library, source: MockMusicSource(failure: .notFound))
        await home.loadRecommendations()
        #expect(home.forYou.isEmpty)
        #expect(home.recommendationsFailed)
    }
}

@Suite(.enabled(if: ProcessInfo.processInfo.environment["MELO_LIVE_TESTS"] == "1"))
@MainActor
struct LiveRecommendationTests {
    @Test func realRadiosGiveVariedSuggestions() async throws {
        let source = YouTubeMusicSource()
        let library = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
        for query in ["Daft Punk One More Time", "Angèle Balance ton quoi"] {
     let found = try await source.search(query, category: .songs).tracks.first
     library.recordPlay(try #require(found), at: .now)
        }
 let home = HomeViewModel(library: library, source: source)
        await home.loadRecommendations()
        for item in home.forYou { print("RECO \(item.track.title) — \(item.track.artistName) (\(item.reason))") }
 #expect(home.forYou.count >= 10)
 #expect(Set(home.forYou.map(\.reason)).count == 2)
        #expect(home.mixes.count == 2)
    }
}
