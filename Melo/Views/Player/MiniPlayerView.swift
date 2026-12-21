import SwiftUI

/// Persistent mini player above the tab bar: square dark panel, 1 px red border,
/// glowing crimson progress line. Tap → full player, swipe up too.
struct MiniPlayerView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
        if let track = player.track {
     let floating = appearance.miniPlayerStyle == .floating
     VStack(spacing: 0) {
  HStack(spacing: 12) {
      ArtworkView(url: track.artworkURL, size: 44, cornerStyle: .square)
   .overlay(Rectangle().strokeBorder(Palette.borderSoft, lineWidth: 1))
      VStack(alignment: .leading, spacing: 2) {
   Text(track.title)
       .font(.subheadline.weight(.semibold))
.lineLimit(1)
   statusLine(for: track)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      .accessibilityLabel(Text("Lecture en cours : \(track.title), \(track.artistName)"))
      .accessibilityHint(Text("Ouvre le lecteur"))
      .accessibilityAddTraits(.isButton)

      playPauseButton
      Button { player.next() } label: {
   Image(systemName: "forward.fill")
       .font(.title3)
.frame(width: 44, height: 44)
      }
      .disabled(!player.canGoNext)
      .accessibilityLabel(Text("Suivant"))
  }
  .padding(.horizontal, 10)
  .padding(.vertical, 8)

  progressLine
     }
     .foregroundStyle(.white)
     .background(Palette.playerBase.opacity(0.96))
     .overlay(Rectangle().strokeBorder(Palette.border.opacity(floating ? 1 : 0), lineWidth: 1))
     .overlay(alignment: .top) { if !floating { Rectangle().fill(Palette.border).frame(height: 1) } }
     .shadow(color: floating ? Palette.glow.opacity(0.6) : .clear, radius: 14)
     .padding(.horizontal, floating ? 8 : 0)
     .padding(.bottom, floating ? 4 : 0)
     .environment(\.colorScheme, .dark)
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

    /// Artist, or an explicit "loading" state so a wait never looks like a freeze.
    @ViewBuilder private func statusLine(for track: Track) -> some View {
 if let error = player.errorMessage {
     Text(error).font(.mono(.caption2)).foregroundStyle(Palette.accent).lineLimit(1)
        } else if player.isLoading && !player.isPlaying {
     HStack(spacing: 6) {
  LoadingDots()
  Text("Chargement").font(.mono(.caption2)).textCase(.uppercase).tracking(1)
     }
     .foregroundStyle(Palette.accent)
        } else {
     Text(track.artistName).font(.mono(.caption)).foregroundStyle(Palette.textSecondary).lineLimit(1)
 }
    }

    /// Crimson progress with a glow; an animated scanning segment while loading.
    private var progressLine: some View {
        GeometryReader { proxy in
     ZStack(alignment: .leading) {
  Rectangle().fill(Palette.borderSoft)
  if player.isLoading && !player.isPlaying {
      ScanningBar(width: proxy.size.width)
  } else {
      Rectangle()
   .fill(Palette.accent)
   .frame(width: proxy.size.width * player.progress)
   .shadow(color: Palette.glow, radius: 4)
  }
     }
        }
 .frame(height: 2)
 .accessibilityHidden(true)
    }

    private var playPauseButton: some View {
 Button { player.togglePlayPause() } label: {
     Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
  .font(.title2)
  .contentTransition(.symbolEffect(.replace))
  .frame(width: 44, height: 44)
        }
 .accessibilityLabel(Text(player.isPlaying ? "Pause" : "Lecture"))
        .meloHaptic(player.isPlaying, enabled: appearance.hapticsEnabled)
    }
}

/// Mini player inside the iOS 26 Liquid Glass bottom accessory: no own background
/// (the system draws the glass capsule). Compact when the tab bar is minimized.
@available(iOS 26.1, *)
struct MiniPlayerAccessory: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
 if let track = player.track {
     let inline = placement == .inline
     HStack(spacing: 10) {
  ArtworkView(url: track.artworkURL, size: inline ? 26 : 32, cornerStyle: .square)
      .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
  VStack(alignment: .leading, spacing: 0) {
      Text(track.title)
   .font(.subheadline.weight(.semibold))
   .lineLimit(1)
      if !inline { status(for: track) }
  }
  .frame(maxWidth: .infinity, alignment: .leading)
  .accessibilityElement(children: .combine)
  .accessibilityLabel(Text("Lecture en cours : \(track.title), \(track.artistName)"))
  .accessibilityHint(Text("Ouvre le lecteur"))
  .accessibilityAddTraits(.isButton)

  Button { player.togglePlayPause() } label: {
      Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
   .font(.title3)
   .contentTransition(.symbolEffect(.replace))
   .frame(width: 36, height: 36)
  }
  .accessibilityLabel(Text(player.isPlaying ? "Pause" : "Lecture"))
  .meloHaptic(player.isPlaying, enabled: appearance.hapticsEnabled)

  if !inline {
      Button { player.next() } label: {
   Image(systemName: "forward.fill")
       .font(.body)
       .frame(width: 32, height: 36)
      }
      .disabled(!player.canGoNext)
      .accessibilityLabel(Text("Suivant"))
  }
     }
     .foregroundStyle(.primary)
     .padding(.horizontal, 12)
     .contentShape(Rectangle())
     .onTapGesture { player.isFullPlayerPresented = true }
     .contextMenu {
  Button(role: .destructive) { player.stop() } label: {
      Label("Arrêter la lecture", systemImage: "stop.fill")
  }
     }
 }
    }

    @ViewBuilder private func status(for track: Track) -> some View {
 if let error = player.errorMessage {
     Text(error).font(.mono(.caption2)).foregroundStyle(Palette.accent).lineLimit(1)
 } else if player.isLoading && !player.isPlaying {
     HStack(spacing: 6) {
  LoadingDots()
  Text("Chargement").font(.mono(.caption2)).textCase(.uppercase).tracking(1)
     }
     .foregroundStyle(Palette.accent)
 } else {
     Text(track.artistName).font(.mono(.caption2)).foregroundStyle(.secondary).lineLimit(1)
 }
    }
}

/// Three blinking squares, terminal-style loading indicator.
struct LoadingDots: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
     let step = reduceMotion ? 3 : Int(context.date.timeIntervalSinceReferenceDate * 4) % 4
     HStack(spacing: 3) {
  ForEach(0..<3) { index in
      Rectangle().frame(width: 4, height: 4).opacity(index < step ? 1 : 0.25)
  }
     }
        }
 .accessibilityHidden(true)
    }
}

/// A short bright segment sweeping across a line while something loads.
struct ScanningBar: View {
    let width: CGFloat
    @State private var phase: CGFloat = -0.3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
 Rectangle()
     .fill(Palette.accent)
     .frame(width: width * 0.3)
     .shadow(color: Palette.glow, radius: 4)
     .offset(x: width * phase)
     .opacity(reduceMotion ? 0.6 : 1)
     .onAppear {
  guard !reduceMotion else { phase = 0.35; return }
  withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) { phase = 1 }
     }
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    VStack {
        Spacer()
        MiniPlayerView()
    }
    .background(Palette.background)
    .meloEnvironment(environment)
    .onAppear { environment.playerViewModel.play(PreviewData.tracks) }
}
