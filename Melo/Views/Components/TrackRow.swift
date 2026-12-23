import SwiftUI

/// Spotify-style song row: square artwork (or index), title, explicit badge + artist, "…" menu.
struct TrackRow: View {
    let track: Track
    var subtitleOverride: String?
    var showsArtwork = true
    var index: Int?
    var showsMenuButton = true

    @Environment(AppearanceSettings.self) private var appearance
    @Environment(PlayerViewModel.self) private var player
    @Environment(LibraryRepository.self) private var library
    @Environment(AppEnvironment.self) private var environment
    @Environment(OfflineStore.self) private var offline
    @State private var isPickingPlaylist = false
    @State private var artistRoute: ArtistRoute?

    private var isCurrent: Bool { player.track?.id == track.id }
    private var artworkSize: CGFloat { appearance.listDensity.artworkSize }

    var body: some View {
        HStack(spacing: 12) {
            SelectionBar(isOn: isCurrent)
            leading

            VStack(alignment: .leading, spacing: 3) {
                Text(track.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                    .lineLimit(1)
                HStack(spacing: 5) {
                    if track.isExplicit { ExplicitBadge() }
                    switch offline.state(of: track.id) {
                    case .downloaded:
                        Image(systemName: "arrow.down.circle.fill").font(.caption2).foregroundStyle(Palette.accent)
                            .accessibilityLabel(Text("Téléchargé"))
                    case .downloading, .queued:
                        Image(systemName: "arrow.down.circle.dotted").font(.caption2).foregroundStyle(Palette.textSecondary)
                            .accessibilityLabel(Text("Téléchargement en cours"))
                    default: EmptyView()
                    }
                    Text(subtitle)
                        .font(.melo(.caption))
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)

            if showsMenuButton { menuButton }
        }
        .padding(.vertical, appearance.listDensity.rowPadding)
        .background(isCurrent ? Palette.wash : .clear, in: Theme.skin.tileShape)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(track.accessibilityDescription))
        .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
        .sheet(isPresented: $isPickingPlaylist) {
            AddToPlaylistSheet(tracks: [track]).meloEnvironment(environment)
        }
        .sheet(item: $artistRoute) { ArtistSheet(route: $0).meloEnvironment(environment) }
    }

    @ViewBuilder private var leading: some View {
        if let index {
            Group {
                if isCurrent {
                    NowPlayingIndicator(isAnimating: player.isPlaying)
                } else {
                    Text("\(index)")
                        .font(.melo(.subheadline))
                        .foregroundStyle(Palette.textSecondary)
                }
            }
            .frame(minWidth: 24)
        } else if showsArtwork {
            ZStack {
                ArtworkView(url: track.artworkURL, size: artworkSize)
                if isCurrent {
                    appearance.artworkCorners.shape(for: artworkSize).fill(.black.opacity(0.4))
                        .frame(width: artworkSize, height: artworkSize)
                    NowPlayingIndicator(isAnimating: player.isPlaying)
                        .tint(.white)
                }
            }
        }
    }

    private var menuButton: some View {
        Menu {
            Button { player.playNext(track) } label: {
                Label("Lire ensuite", systemImage: "text.line.first.and.arrowtriangle.forward")
            }
            Button { player.addToQueue(track) } label: {
                Label("Ajouter à la file", systemImage: "text.badge.plus")
            }
            if let route = ArtistRoute(track) {
                Button { artistRoute = route } label: { Label("Voir l'artiste", systemImage: "person.crop.circle") }
            }
            Divider()
            Button { library.toggleFavorite(track) } label: {
                library.isFavorite(track.id)
                    ? Label("Retirer des favoris", systemImage: "heart.slash")
                    : Label("Ajouter aux favoris", systemImage: "heart")
            }
            Button { isPickingPlaylist = true } label: {
                Label("Ajouter à une playlist", systemImage: "music.note.list")
            }
            DownloadTrackButton(track: track, offline: offline)
            ShareLink(item: URL(string: "https://music.youtube.com/watch?v=\(track.id)")!) {
                Label("Partager", systemImage: "square.and.arrow.up")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.textSecondary)
                .frame(width: 36, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text("Plus d'options"))
    }

    private var subtitle: String {
        if let subtitleOverride { return subtitleOverride }
        return [track.artistName, track.formattedDuration].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

/// Small "E" badge shown before the artist of explicit tracks.
struct ExplicitBadge: View {
    var body: some View {
        Text("E")
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .foregroundStyle(Palette.accent)
            .frame(width: 14, height: 14)
            .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
            .accessibilityLabel(Text("Explicite"))
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    List {
        ForEach(PreviewData.tracks) { TrackRow(track: $0).meloRow() }
        TrackRow(track: PreviewData.track, index: 1).meloRow()
    }
    .meloListStyle()
    .meloEnvironment(environment)
}
