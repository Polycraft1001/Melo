import SwiftUI

/// List of the automatic playlists.
struct SmartPlaylistsView: View {
    var body: some View {
        List(SmartPlaylist.allCases) { playlist in
            NavigationLink { SmartPlaylistView(playlist: playlist) } label: {
                Label { Text(playlist.title) } icon: {
                    Image(systemName: playlist.symbol).foregroundStyle(Palette.accent)
                }
                .padding(.vertical, 8)
            }
            .meloRow()
        }
        .meloListStyle()
        .navigationTitle("Playlists intelligentes")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SmartPlaylistView: View {
    let playlist: SmartPlaylist
    @Environment(LibraryRepository.self) private var library
    @Environment(PlayerViewModel.self) private var player
    /// Read once per visit: the whole history can be long, and the order must not move while listening.
    @State private var tracks: [Track]?

    var body: some View {
        List {
            if let tracks {
                PlayAllButtons(tracks: tracks).meloRow(top: 12, bottom: 12)
                if tracks.isEmpty {
                    Text("Aucun titre pour le moment.")
                        .font(.footnote)
                        .foregroundStyle(Palette.textSecondary)
                        .meloRow()
                }
                ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                    Button { player.play(tracks, startAt: index) } label: { TrackRow(track: track) }
                        .buttonStyle(.plain)
                        .trackActions(track)
                        .meloRow()
                }
            }
        }
        .meloListStyle()
        .navigationTitle(Text(playlist.title))
        .navigationBarTitleDisplayMode(.inline)
        .task { if tracks == nil { tracks = playlist.tracks(in: library) } }
    }
}
