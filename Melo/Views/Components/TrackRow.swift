import SwiftUI

/// Standard song row: artwork, title, artist · duration, playing indicator, menu.
struct TrackRow: View {
    let track: Track
    var subtitleOverride: String?
    var showsArtwork = true
    var index: Int?

    @Environment(AppearanceSettings.self) private var appearance
    @Environment(PlayerViewModel.self) private var player

    private var isCurrent: Bool { player.track?.id == track.id }

    var body: some View {
 HStack(spacing: 12) {
     if let index {
  Group {
      if isCurrent {
   NowPlayingIndicator(isAnimating: player.isPlaying)
      } else {
   Text("\(index)")
.font(.subheadline.monospacedDigit())
.foregroundStyle(.secondary)
      }
  }
  .frame(minWidth: 24)
     } else if showsArtwork {
  ZStack {
      ArtworkView(url: track.artworkURL, size: appearance.listDensity.artworkSize)
      if isCurrent {
   Rectangle().fill(.black.opacity(0.35))
.frame(width: appearance.listDensity.artworkSize, height: appearance.listDensity.artworkSize)
.clipShape(appearance.artworkCorners.shape(for: appearance.listDensity.artworkSize))
   NowPlayingIndicator(isAnimating: player.isPlaying)
.tint(.white)
      }
  }
     }

     VStack(alignment: .leading, spacing: 2) {
  Text(track.title)
      .font(.body)
      .fontWeight(isCurrent ? .semibold : .regular)
      .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
      .lineLimit(1)
  HStack(spacing: 4) {
      if track.isExplicit {
   Image(systemName: "e.square.fill")
.font(.caption)
.foregroundStyle(.secondary)
.accessibilityLabel(Text("Explicite"))
      }
      Text(subtitle)
   .font(.subheadline)
   .foregroundStyle(.secondary)
   .lineLimit(1)
  }
     }
     Spacer(minLength: 0)
        }
 .padding(.vertical, appearance.listDensity.rowPadding)
 .contentShape(Rectangle())
 .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(track.accessibilityDescription))
 .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
    }

    private var subtitle: String {
 if let subtitleOverride { return subtitleOverride }
 return [track.artistName, track.formattedDuration].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    List {
        ForEach(PreviewData.tracks) { TrackRow(track: $0) }
 TrackRow(track: PreviewData.track, index: 1)
    }
    .listStyle(.plain)
    .environment(environment.appearance)
    .environment(environment.playerViewModel)
}
