import SwiftUI

/// Persistent mini player above the tab bar. Tap → full player, swipe up too.
struct MiniPlayerView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
 if let track = player.track {
     let floating = appearance.miniPlayerStyle == .floating
     VStack(spacing: 0) {
  HStack(spacing: 12) {
      ArtworkView(url: track.artworkURL, size: 44)
      VStack(alignment: .leading, spacing: 1) {
   Text(track.title)
.font(.subheadline.weight(.semibold))
.lineLimit(1)
   Text(player.errorMessage ?? track.artistName)
.font(.caption)
.foregroundStyle(player.errorMessage == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.red))
.lineLimit(1)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      .accessibilityLabel(Text("Lecture en cours : \(track.title), \(track.artistName)"))
      .accessibilityHint(Text("Ouvre le lecteur"))
      .accessibilityAddTraits(.isButton)

      playPauseButton
      Button {
   player.next()
      } label: {
   Image(systemName: "forward.fill")
.font(.title3)
.frame(width: 44, height: 44)
      }
      .disabled(!player.canGoNext)
      .accessibilityLabel(Text("Suivant"))
  }
  .padding(.horizontal, floating ? 10 : 16)
  .padding(.vertical, 8)

  // Thin progress line.
  GeometryReader { proxy in
      Capsule()
   .fill(.tint)
   .frame(width: proxy.size.width * player.progress, height: 2)
  }
  .frame(height: 2)
  .padding(.horizontal, floating ? 14 : 0)
  .accessibilityHidden(true)
     }
     .foregroundStyle(.primary)
     .background {
  if floating {
      RoundedRectangle(cornerRadius: 16, style: .continuous)
   .fill(.regularMaterial)
   .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
  } else {
      Rectangle().fill(.bar)
  }
     }
     .padding(.horizontal, floating ? 8 : 0)
     .padding(.bottom, floating ? 4 : 0)
     .contentShape(Rectangle())
     .onTapGesture { player.isFullPlayerPresented = true }
     .gesture(DragGesture(minimumDistance: 20).onEnded { value in
  if value.translation.height < -30 { player.isFullPlayerPresented = true }
     })
     .contextMenu {
  Button(role: .destructive) { player.stop() } label: {
      Label("Arrêter la lecture", systemImage: "stop.fill")
  }
     }
     .transition(.move(edge: .bottom).combined(with: .opacity))
 }
    }

    private var playPauseButton: some View {
 Button {
     player.togglePlayPause()
        } label: {
     ZStack {
  if player.isLoading && !player.isPlaying {
      ProgressView()
  } else {
      Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
   .font(.title2)
   .contentTransition(.symbolEffect(.replace))
  }
     }
     .frame(width: 44, height: 44)
 }
 .accessibilityLabel(Text(player.isPlaying ? "Pause" : "Lecture"))
 .meloHaptic(player.isPlaying, enabled: appearance.hapticsEnabled)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    VStack {
 Spacer()
 MiniPlayerView()
    }
    .environment(environment.appearance)
    .environment(environment.playerViewModel)
    .onAppear { environment.playerViewModel.play(PreviewData.tracks) }
}
