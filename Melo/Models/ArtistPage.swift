import Foundation

/// Full artist page: header, popular tracks, then shelves (albums, singles, videos…).
struct ArtistPage: Sendable {
    /// Page listing every release of a kind ("Albums", "Singles et EP").
    struct More: Hashable, Sendable {
 let browseID: String
        let params: String?
    }

    struct Section: Identifiable, Sendable {
        let title: String
 let items: [SearchItem]
        var more: More?
        var id: String { title }
    }

    var artist: Artist
    var about: String?
    var topTracks: [Track]
    /// Playlist with all the popular tracks, when the source gives one.
    var allTracksPlaylistID: String?
    var sections: [Section]
}

/// Opens an artist page. `id` is nil when only the name is known (e.g. listening history).
struct ArtistRoute: Hashable, Identifiable {
    var artistID: String?
    var name: String
    var artworkURL: URL?
    var id: String { artistID ?? name }

    init(artistID: String?, name: String, artworkURL: URL? = nil) {
        self.artistID = artistID
        self.name = name
        self.artworkURL = artworkURL
    }

    init(_ artist: Artist) {
        self.init(artistID: artist.id, name: artist.name, artworkURL: artist.artworkURL)
    }

    /// `nil` when the track has no artist. The cover is not passed: it is not a photo of the artist.
    init?(_ track: Track) {
        let name = HomeViewModel.mainArtist(track.artistName)
        guard !name.isEmpty else { return nil }
        self.init(artistID: track.artistID, name: name)
    }
}

/// Opens the grid of all the releases of an artist.
struct ReleasesRoute: Hashable {
    let title: String
    let more: ArtistPage.More
}
