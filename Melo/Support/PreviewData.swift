import Foundation

/// Static sample data for SwiftUI `#Preview`s and unit tests.
/// Never used by the real app at runtime.
enum PreviewData {
    static let artwork = URL(string: "https://picsum.photos/seed/melo/544")

    static let tracks: [Track] = [
 Track(id: "preview-1", title: "Nuit étoilée", artistName: "Léa Moreau",
       albumTitle: "Horizons", duration: 214, artworkURL: artwork),
        Track(id: "preview-2", title: "Sous la pluie", artistName: "Les Satellites",
       albumTitle: "Orbites", duration: 187, artworkURL: artwork),
        Track(id: "preview-3", title: "Un titre volontairement très long pour tester la troncature",
       artistName: "Collectif Bastille", duration: 3725, artworkURL: nil, isExplicit: true),
        Track(id: "preview-4", title: "Matin calme", artistName: "Nao",
       duration: 158, artworkURL: artwork),
    ]

    static let track = tracks[0]

    static let artist = Artist(id: "UC-preview", name: "Léa Moreau",
          artworkURL: artwork, subtitle: "1,2 M d'abonnés")

    static let album = Album(id: "MPREb_preview", title: "Horizons", artistName: "Léa Moreau",
 year: "2025", artworkURL: artwork, tracks: tracks)

    static let playlist = Playlist(id: "PL-preview", title: "Découvertes de la semaine",
       author: "Melo", trackCount: tracks.count,
artworkURL: artwork, tracks: tracks)

    static let artistPage = ArtistPage(
        artist: artist, about: "Autrice et compositrice.", topTracks: tracks, allTracksPlaylistID: "PL-preview",
        sections: [
            ArtistPage.Section(title: "Albums", items: [.album(album)],
   more: ArtistPage.More(browseID: "MPAD-preview", params: nil)),
     ArtistPage.Section(title: "Playlists", items: [.playlist(playlist)]),
 ])

    static let searchResult = SearchResult(
        query: "lea",
 category: .all,
        items: [.artist(artist)] + tracks.map(SearchItem.track) + [.album(album), .playlist(playlist)],
        continuation: "preview-continuation"
    )
}
