import SwiftUI

/// Full-screen player.
struct FullPlayerView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var dragOffset: CGFloat = 0
    @State private var isShowingLyrics = false

    var body: some View {
 @Bindable var player = player
        GeometryReader { proxy in
     let artworkSize = min(proxy.size.width - 48, proxy.size.height * 0.42)
     VStack(spacing: 0) {
  header
  Spacer(minLength: 12)
  artwork(size: artworkSize)
  Spacer(minLength: 16)
  VStack(spacing: dynamicTypeSize.isAccessibilitySize ? 16 : 24) {
      titleRow
      ProgressBar()
      transportControls
      secondaryControls
  }
  .padding(.horizontal, 24)
  .padding(.bottom, 12)
     }
     .frame(maxWidth: .infinity, maxHeight: .infinity)
 }
        .background { PlayerBackground() }
 .preferredColorScheme(appearance.playerBackground.forcesDarkScheme ? .dark : nil)
 .tint(appearance.playerBackground.forcesDarkScheme ? .white : appearance.resolvedAccent)
 .offset(y: dragOffset)
 .gesture(dismissGesture)
 .sheet(isPresented: $isShowingLyrics) {
     LyricsView().meloEnvironment(environment)
 }
 .sheet(isPresented: $player.isQueuePresented) {
     QueueView().meloEnvironment(environment)
 }
    }

    @Environment(AppEnvironment.self) private var environment

    // MARK: - Parts

    private var header: some View {
 HStack {
     Button { dismiss() } label: {
  Image(systemName: "chevron.down")
      .font(.title3.weight(.semibold))
      .frame(width: 44, height: 44)
     }
     .accessibilityLabel(Text("Fermer le lecteur"))
     Spacer()
     VStack(spacing: 0) {
  Text("// EN LECTURE")
      .font(.mono(.caption2, weight: .bold))
      .tracking(1.6)
      .foregroundStyle(Palette.accent)
  if let album = player.track?.albumTitle {
      Text(album).font(.caption).lineLimit(1)
  }
     }
     Spacer()
     Menu {
  if let track = player.track {
      ShareLink(item: URL(string: "https://music.youtube.com/watch?v=\(track.id)")!) {
   Label("Partager", systemImage: "square.and.arrow.up")
      }
  }
  SleepTimerMenu(service: player.service)
  if let track = player.track {
      Button { player.startRadio(from: track) } label: {
   Label("Lancer la radio", systemImage: "dot.radiowaves.left.and.right")
      }
  }
  Button(role: .destructive) { player.stop() } label: {
      Label("Arrêter la lecture", systemImage: "stop.fill")
  }
     } label: {
  Image(systemName: "ellipsis")
      .font(.title3.weight(.semibold))
      .frame(width: 44, height: 44)
     }
     .accessibilityLabel(Text("Plus d'options"))
 }
        .foregroundStyle(.primary)
 .padding(.horizontal, 12)
    }

    private func artwork(size: CGFloat) -> some View {
 ArtworkView(url: player.track?.artworkURL, size: size)
     .shadow(color: .black.opacity(0.35), radius: 24, y: 12)
     .scaleEffect(player.isPlaying ? 1 : 0.86)
     .animation(.spring(response: 0.45, dampingFraction: 0.75), value: player.isPlaying)
     .id(player.track?.id)
     .transition(.opacity)
     .gesture(DragGesture(minimumDistance: 30).onEnded { value in
  guard abs(value.translation.width) > abs(value.translation.height) else { return }
  if value.translation.width < -60 { player.next() }
  if value.translation.width > 60 { player.previous() }
     })
     .accessibilityAction(named: Text("Suivant")) { player.next() }
     .accessibilityAction(named: Text("Précédent")) { player.previous() }
    }

    private var titleRow: some View {
 HStack(alignment: .center, spacing: 12) {
     VStack(alignment: .leading, spacing: 4) {
  Text(player.track?.title ?? "")
      .font(.title2.bold())
      .lineLimit(2)
  Text(player.track?.artistName ?? "")
      .font(.title3)
      .foregroundStyle(.secondary)
      .lineLimit(1)
  if let error = player.errorMessage {
      Label(error, systemImage: "exclamationmark.triangle.fill")
   .font(.footnote)
   .foregroundStyle(.orange)
   .lineLimit(2)
  }
     }
     .frame(maxWidth: .infinity, alignment: .leading)
     .accessibilityElement(children: .combine)

     Button { player.toggleFavorite() } label: {
  Image(systemName: player.isFavorite ? "heart.fill" : "heart")
      .font(.title2)
      .foregroundStyle(player.isFavorite ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
      .symbolEffect(.bounce, value: player.isFavorite)
      .frame(width: 44, height: 44)
     }
     .accessibilityLabel(Text(player.isFavorite ? "Retirer des favoris" : "Ajouter aux favoris"))
     .meloHaptic(player.isFavorite, enabled: appearance.hapticsEnabled)
 }
    }

    private var transportControls: some View {
 HStack {
     Button { player.previous() } label: {
  Image(systemName: "backward.fill").font(.system(size: 30))
      .frame(width: 64, height: 64)
     }
     .accessibilityLabel(Text("Précédent"))
     Spacer()
     Button { player.togglePlayPause() } label: {
  ZStack {
      // Same look as BigPlayButton: square, deep crimson, light frame and glow.
      Rectangle().fill(Palette.accentDeep).frame(width: 76, height: 76)
   .overlay(Rectangle().strokeBorder(Color(hex: 0xFF8787), lineWidth: 1))
   .shadow(color: Palette.glow, radius: 14)
      if player.isLoading && !player.isPlaying {
   ProgressView().tint(Color(hex: 0xFFF4F4)).controlSize(.large)
      } else {
   Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
.font(.system(size: 32, weight: .bold))
.foregroundStyle(Color(hex: 0xFFF4F4))
.contentTransition(.symbolEffect(.replace))
.offset(x: player.isPlaying ? 0 : 2)
      }
  }
     }
     .buttonStyle(PressableButtonStyle())
     .accessibilityLabel(Text(player.isPlaying ? "Pause" : "Lecture"))
     .meloHaptic(player.isPlaying, enabled: appearance.hapticsEnabled)
     Spacer()
     Button { player.next() } label: {
  Image(systemName: "forward.fill").font(.system(size: 30))
      .frame(width: 64, height: 64)
     }
     .disabled(!player.canGoNext)
     .accessibilityLabel(Text("Suivant"))
 }
        .foregroundStyle(.primary)
 .buttonStyle(PressableButtonStyle())
 .padding(.horizontal, 12)
    }

    private var secondaryControls: some View {
 HStack {
     toggleButton(symbol: "shuffle", isOn: player.isShuffled,
    label: player.isShuffled ? "Lecture aléatoire activée" : "Lecture aléatoire désactivée") {
  player.toggleShuffle()
     }
     Spacer()
     AirPlayButton()
  .frame(width: 44, height: 44)
  .accessibilityLabel(Text("AirPlay"))
     Spacer()
     Button { isShowingLyrics = true } label: {
  Image(systemName: "quote.bubble")
      .font(.title3)
      .frame(width: 44, height: 44)
     }
     .foregroundStyle(.secondary)
     .accessibilityLabel(Text("Paroles"))
     Spacer()
     Button { player.isQueuePresented = true } label: {
  Image(systemName: "list.bullet")
      .font(.title3)
      .frame(width: 44, height: 44)
     }
     .foregroundStyle(.secondary)
     .accessibilityLabel(Text("File d'attente"))
     Spacer()
     toggleButton(symbol: player.repeatMode.systemImage, isOn: player.repeatMode != .off,
    label: player.repeatMode.accessibilityLabel) {
  player.cycleRepeat()
     }
 }
    }

    private func toggleButton(symbol: String, isOn: Bool, label: LocalizedStringResource,
    action: @escaping () -> Void) -> some View {
 Button(action: action) {
     Image(systemName: symbol)
  .font(.title3.weight(isOn ? .bold : .regular))
  .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
  .frame(width: 44, height: 44)
  .background {
      if isOn { Rectangle().fill(Palette.wash).overlay(Rectangle().strokeBorder(Palette.border, lineWidth: 1)) }
  }
  .contentTransition(.symbolEffect(.replace))
 }
 .accessibilityLabel(Text(label))
 .accessibilityAddTraits(isOn ? .isSelected : [])
 .meloHaptic(isOn, enabled: appearance.hapticsEnabled)
    }

    private var dismissGesture: some Gesture {
 DragGesture(minimumDistance: 20)
     .onChanged { value in
  guard value.translation.height > 0,
 abs(value.translation.height) > abs(value.translation.width) else { return }
  dragOffset = value.translation.height
     }
     .onEnded { value in
  if value.translation.height > 140 || value.predictedEndTranslation.height > 400 {
      dismiss()
  }
  withAnimation(.spring) { dragOffset = 0 }
     }
    }
}

/// Seekable progress bar with times.
private struct ProgressBar: View {
    @Environment(PlayerViewModel.self) private var player
    @State private var isDragging = false

    var body: some View {
 VStack(spacing: 6) {
     GeometryReader { proxy in
  let width = proxy.size.width
  ZStack(alignment: .leading) {
      // Terminal style: square bar, 1 px frame, crimson fill with a soft glow.
      Rectangle().fill(Palette.field)
   .overlay(Rectangle().strokeBorder(Palette.borderSoft, lineWidth: 1))
      Rectangle().fill(Palette.accent)
   .frame(width: max(0, width * player.progress))
   .shadow(color: Palette.glow, radius: isDragging ? 8 : 4)
  }
  .frame(height: isDragging ? 10 : 6)
  .frame(maxHeight: .infinity)
  .contentShape(Rectangle())
  .gesture(DragGesture(minimumDistance: 0)
      .onChanged { value in
   isDragging = true
   player.beginScrubbing(at: min(max(value.location.x / width, 0), 1))
      }
      .onEnded { _ in
   isDragging = false
   player.endScrubbing()
      })
  .animation(.spring(response: 0.3), value: isDragging)
     }
     .frame(height: 24)

     HStack {
  Text(player.elapsedText)
  Spacer()
  Text(player.remainingText)
     }
     .font(.mono(.caption))
     .foregroundStyle(Palette.textSecondary)
 }
 .accessibilityElement()
        .accessibilityLabel(Text("Position de lecture"))
 .accessibilityValue(Text("\(player.elapsedText) sur \(DurationFormatter.string(from: player.duration))"))
 .accessibilityAdjustableAction { direction in
     player.skip(by: direction == .increment ? 10 : -10)
 }
    }
}

/// Background following the user's style and the artwork color.
private struct PlayerBackground: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
 ZStack {
     switch appearance.playerBackground {
     case .artworkBlur:
  Color.black
  ArtworkView(url: player.track?.artworkURL, size: 600, cornerStyle: .square)
      .blur(radius: 60)
      .scaleEffect(1.6)
      .opacity(0.9)
  LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.65)], startPoint: .top, endPoint: .bottom)
     case .gradient:
  ZStack {
      Color.black
      LinearGradient(colors: [appearance.playerColor, appearance.playerColor.opacity(0.15)],
       startPoint: .top, endPoint: .bottom)
  }
     case .plain:
  Palette.playerBase
     }
 }
 .ignoresSafeArea()
 .animation(.easeInOut(duration: 0.6), value: appearance.playerColor)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    FullPlayerView()
        .meloEnvironment(environment)
        .onAppear { environment.playerViewModel.play(PreviewData.tracks) }
}
