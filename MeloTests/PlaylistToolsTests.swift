import Foundation
import SwiftData
import Testing
@testable import Melo

@MainActor
struct PlaylistToolsTests {
    private func track(_ id: String, _ title: String, _ artist: String, _ duration: TimeInterval? = nil, album: String? = nil) -> Track {
        Track(id: id, title: title, artistName: artist, albumTitle: album, duration: duration)
    }

    private var rows: [PlaylistTools.Row] {
        let base = Date(timeIntervalSince1970: 0)
        return [
     track("a", "Zombie", "The Cranberries", 306),
     track("b", "Alors on danse", "Stromae", 206, album: "Cheese"),
     track("c", "Éblouie par la nuit", "Zaz", nil),
     track("d", "Papaoutai", "Stromae", 232),
 ].enumerated().map { .init(index: $0.offset, track: $0.element, addedAt: base.addingTimeInterval(Double($0.offset))) }
    }

    // MARK: Sort and filter

    @Test func customOrderKeepsPlaylistOrder() {
        #expect(PlaylistTools.arrange(rows, order: .custom, filter: "").map(\.track.id) == ["a", "b", "c", "d"])
    }

    @Test func sortsByTitleIgnoringAccents() {
 #expect(PlaylistTools.arrange(rows, order: .title, filter: "").map(\.track.id) == ["b", "c", "d", "a"])
    }

    @Test func sortsByArtistThenTitle() {
 #expect(PlaylistTools.arrange(rows, order: .artist, filter: "").map(\.track.id) == ["b", "d", "a", "c"])
    }

    @Test func sortsByDurationWithUnknownLast() {
 #expect(PlaylistTools.arrange(rows, order: .duration, filter: "").map(\.track.id) == ["b", "d", "a", "c"])
    }

    @Test func sortsByRecentlyAdded() {
 #expect(PlaylistTools.arrange(rows, order: .recentlyAdded, filter: "").map(\.track.id) == ["d", "c", "b", "a"])
    }

    @Test func filtersOnTitleArtistAndAlbum() {
 #expect(PlaylistTools.arrange(rows, order: .custom, filter: "stromae").map(\.track.id) == ["b", "d"])
 #expect(PlaylistTools.arrange(rows, order: .custom, filter: "EBLOUIE").map(\.track.id) == ["c"])
 #expect(PlaylistTools.arrange(rows, order: .custom, filter: "cheese").map(\.track.id) == ["b"])
 #expect(PlaylistTools.arrange(rows, order: .custom, filter: "rien").isEmpty)
    }

    // MARK: Export

    @Test func textExportReadsBackInTheImporter() {
        let tracks = rows.map(\.track)
        let text = PlaylistTools.export(tracks, name: "Mix", format: .text)
 let parsed = PlaylistImportParser.textList(text)
        #expect(parsed.map(\.title) == tracks.map(\.title))
 #expect(parsed.map(\.artist) == tracks.map(\.artistName))
    }

    @Test func csvExportEscapesAndReadsBack() {
        let tracks = [track("x", "Harder, Better", "Daft \"Punk\"", 224)]
        let csv = PlaylistTools.export(tracks, name: "Mix", format: .csv)
        #expect(csv.contains(#""Harder, Better","Daft ""Punk""",,224000,x"#))
 let parsed = PlaylistImportParser.textList(csv)
 #expect(parsed.first?.title == "Harder, Better")
 #expect(parsed.first?.artist == #"Daft "Punk""#)
        #expect(parsed.first?.duration == 224)
    }

    @Test func youtubeLinksAreSplitBy50() {
 let tracks = (0..<120).map { track("id\($0)", "T\($0)", "A") }
 let links = PlaylistTools.youtubeMusicLinks(tracks)
 #expect(links.count == 3)
 #expect(links[0].absoluteString.hasPrefix("https://www.youtube.com/watch_videos?video_ids=id0,id1,"))
 #expect(links[2].absoluteString.hasSuffix("id119"))
    }

    @Test func fileNameIsSafe() {
 #expect(PlaylistTools.fileName(for: "Rap/FR: 2026?", format: .csv) == "Rap-FR- 2026-.csv")
 #expect(PlaylistTools.fileName(for: "  ", format: .text) == "Playlist.txt")
    }

    // MARK: Duplicates and adding to an existing playlist

    @Test func duplicatesAreRemovedKeepingTheFirst() throws {
        let library = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
        let t = rows.map(\.track)
        let playlist = library.createPlaylist(named: "Mix", tracks: [t[0], t[1], t[0], t[2], t[1]])
        #expect(library.duplicateEntries(in: playlist).count == 2)
 #expect(library.removeDuplicates(in: playlist) == 2)
        #expect(playlist.tracks.map(\.id) == ["a", "b", "c"])
 #expect(library.removeDuplicates(in: playlist) == 0)
    }

    @Test func addMissingSkipsTracksAlreadyThere() throws {
        let library = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
        let t = rows.map(\.track)
        let playlist = library.createPlaylist(named: "Mix", tracks: [t[0], t[1]])
 #expect(library.addMissing([t[1], t[2], t[2], t[3]], to: playlist) == 2)
        #expect(playlist.tracks.map(\.id) == ["a", "b", "c", "d"])
    }

    @Test func importAddsToAnExistingPlaylist() async throws {
        let library = LibraryRepository(context: ModelContext(try MeloSchema.makeContainer(inMemory: true)))
        let known = track("k", "Alors on danse", "Stromae", 206)
        let fresh = track("f", "Papaoutai", "Stromae", 232)
        let playlist = library.createPlaylist(named: "Stromae", tracks: [known])
        let viewModel = ImportViewModel(source: MockMusicSource(tracks: [known, fresh]), library: library)
 // The mock matches the whole query inside one field: titles alone are found.
        viewModel.input = "Alors on danse\nPapaoutai"
 viewModel.start()
        for _ in 0..<200 where viewModel.phase != .preview { try await Task.sleep(for: .milliseconds(10)) }
        #expect(viewModel.selectedTracks.count == 2)

        viewModel.targetPlaylistID = playlist.playlistID
 #expect(viewModel.newTrackCount == 1)
 #expect(viewModel.save()?.playlistID == playlist.playlistID)
        #expect(playlist.tracks.map(\.id) == ["k", "f"])
        #expect(library.playlists.count == 1)
    }
}
