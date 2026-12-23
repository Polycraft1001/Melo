import SwiftUI

/// Context menu / swipe actions shared by every track list.
struct TrackActions: ViewModifier {
    let track: Track
    /// Extra destructive action, e.g. "Remove from playlist".
    var removal: (label: LocalizedStringKey, action: () -> Void)?
    /// Adds "Ne plus recommander".
    var isRecommendation = false

    @Environment(PlayerViewModel.self) private var player
    @Environment(LibraryRepository.self) private var library
    @Environment(AppEnvironment.self) private var environment
    @Environment(OfflineStore.self) private var offline
    @State private var isPickingPlaylist = false
    @State private var artistRoute: ArtistRoute?

    func body(content: Content) -> some View {
        content
            .contextMenu {
                menuItems
            } preview: {
                TrackPreview(track: track).meloEnvironment(environment)
            }
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                Button {
                    player.playNext(track)
                } label: {
                    Label("Lire ensuite", systemImage: "text.line.first.and.arrowtriangle.forward")
                }
                .tint(.indigo)
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: removal != nil) {
                if let removal {
                    Button(role: .destructive, action: removal.action) {
                        Label(removal.label, systemImage: "trash")
                    }
                }
                Button {
                    player.addToQueue(track)
                } label: {
                    Label("Ajouter à la file", systemImage: "text.badge.plus")
                }
                .tint(.orange)
            }
            .sheet(isPresented: $isPickingPlaylist) {
                AddToPlaylistSheet(tracks: [track]).meloEnvironment(environment)
            }
            .sheet(item: $artistRoute) { ArtistSheet(route: $0).meloEnvironment(environment) }
    }

    @ViewBuilder private var menuItems: some View {
        if !track.isLocal {
            Button {
                player.startRadio(from: track)
            } label: {
                Label("Lancer la radio", systemImage: "dot.radiowaves.left.and.right")
            }
        }
        if let route = ArtistRoute(track) {
            Button { artistRoute = route } label: { Label("Voir l'artiste", systemImage: "person.crop.circle") }
        }
        Button {
            player.playNext(track)
        } label: {
            Label("Lire ensuite", systemImage: "text.line.first.and.arrowtriangle.forward")
        }
        Button {
            player.addToQueue(track)
        } label: {
            Label("Ajouter à la file", systemImage: "text.badge.plus")
        }
        Divider()
        Button {
            library.toggleFavorite(track)
        } label: {
            library.isFavorite(track.id)
                ? Label("Retirer des favoris", systemImage: "heart.slash")
                : Label("Ajouter aux favoris", systemImage: "heart")
        }
        Button {
            isPickingPlaylist = true
        } label: {
            Label("Ajouter à une playlist", systemImage: "music.note.list")
        }
        DownloadTrackButton(track: track, offline: offline)
        if let url = track.shareURL {
            ShareLink(item: url) { Label("Partager", systemImage: "square.and.arrow.up") }
        }
        if isRecommendation { blockMenu }
        if let removal {
            Divider()
            Button(role: .destructive, action: removal.action) {
                Label(removal.label, systemImage: "trash")
            }
        }
    }

    private var blockMenu: some View {
        Menu {
            Button("Ce titre") { withAnimation { RecommendationBlocklist.shared.block(track) } }
            Button("Cet artiste") { withAnimation { RecommendationBlocklist.shared.blockArtist(of: track) } }
        } label: {
            Label("Ne plus recommander", systemImage: "hand.thumbsdown")
        }
    }
}

private struct TrackPreview: View {
    let track: Track

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ArtworkView(url: track.artworkURL, size: 240)
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title).font(.headline).lineLimit(2)
                Text(track.artistName).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(width: 272)
    }
}

extension View {
    func trackActions(_ track: Track, removal: (label: LocalizedStringKey, action: () -> Void)? = nil,
                      isRecommendation: Bool = false) -> some View {
        modifier(TrackActions(track: track, removal: removal, isRecommendation: isRecommendation))
    }
}
