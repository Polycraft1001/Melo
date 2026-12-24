import SwiftUI

/// Header of a collection page: big cover staged like the theme, title, meta,
/// action row with shuffle + big play button.
struct CollectionHeader: View {
    let title: String
    let subtitle: String
    let detail: String
    let artworkURL: URL?
    var mosaic: [URL]?
    /// Replaces the cover (e.g. Liked Songs gradient).
    var customArtwork: AnyView?
    let tracks: [Track]
    var extraActions: AnyView?

    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            CollectionCover(title: title) { cover }
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
                .padding(.bottom, 6)

            Text(title)
                .meloHeading(.title)
                .lineLimit(3)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.subheadline.weight(.semibold))
            }
            if !detail.isEmpty {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Palette.textSecondary)
            }

            HStack(spacing: 20) {
                if let extraActions { extraActions }
                Spacer()
                Button { player.shufflePlay(tracks) } label: {
                    Image(systemName: "shuffle")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Palette.textSecondary)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("Lecture aléatoire"))
                BigPlayButton(isPlaying: player.isPlaying(tracks)) {
                    player.playOrToggle(tracks)
                }
                .meloHaptic(player.isPlaying(tracks), enabled: appearance.hapticsEnabled)
            }
            .disabled(tracks.isEmpty)
            .opacity(tracks.isEmpty ? 0.5 : 1)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    @ViewBuilder private var cover: some View {
        if let customArtwork {
            customArtwork
        } else if let mosaic {
            PlaylistMosaicView(urls: mosaic, size: 230)
        } else {
            ArtworkView(url: artworkURL, size: 230)
        }
    }
}
