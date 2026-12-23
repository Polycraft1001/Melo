import Foundation
import SwiftData
import Testing
@testable import Melo

@MainActor
struct HomeViewModelTests {
    private func track(_ id: String, _ artist: String) -> Track {
 Track(id: id, title: "Titre \(id)", artistName: artist)
    }

    private func makeLibrary() throws -> LibraryRepository {
 LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
    }

    @Test func mainArtistDropsFeaturings() {
 #expect(HomeViewModel.mainArtist("Daft Punk, Pharrell Williams") == "Daft Punk")
 #expect(HomeViewModel.mainArtist("Orelsan feat. Stromae") == "Orelsan")
 #expect(HomeViewModel.mainArtist("Ninho & Jul") == "Ninho")
 #expect(HomeViewModel.mainArtist("Angèle") == "Angèle")
        #expect(HomeViewModel.mainArtist("Angèle et Roméo Elvis") == "Angèle")
    }

    @Test func discoveryKeepsUnheardTracksOfTheArtist() {
 let tracks = [track("a", "Daft Punk"), track("b", "Daft Punk"), track("c", "Justice"),
 track("b", "Daft Punk"), track("d", "Daft Punk, Pharrell Williams")]
 let result = HomeViewModel.discoveryTracks(tracks, artist: "Daft Punk", known: ["a"])
 #expect(result.map(\.id) == ["b", "d"])
    }

    @Test func topArtistsRankByPlaysAndLikes() throws {
 let library = try makeLibrary()
 let start = Date(timeIntervalSince1970: 1_000_000)
 library.recordPlay(track("1", "Angèle"), at: start)
 library.recordPlay(track("2", "Angèle, Roméo Elvis"), at: start.addingTimeInterval(300))
 library.recordPlay(track("3", "Stromae"), at: start.addingTimeInterval(600))
 library.setFavorite(track("4", "Angèle"), true)
 let home = HomeViewModel(library: library)
 #expect(home.topArtists.map(\.name) == ["Angèle", "Stromae"])
 #expect(home.topArtists.first?.playCount == 3)
 #expect(home.lastTrack?.id == "3")
    }
}
