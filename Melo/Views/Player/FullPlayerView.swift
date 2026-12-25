import SwiftUI

/// Full-screen player.
struct FullPlayerView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragOffset: CGFloat = 0
    /// The cover follows the finger.
    @State private var swipe: CGFloat = 0
    /// Direction of the animation between two tracks.
    @State private var isGoingForward = true
    @State private var isShowingLyrics = false
    @State private var isShowingSound = false
    @State private var isShowingRave = false
    @State private var isChoosingSleepTimer = false
    @State private var artistRoute: ArtistRoute?

    /// Live station: no seek bar, lyrics, artist page, shuffle, repeat nor effects.
    private var isLive: Bool { player.track?.isLive == true }

    private var showsVisualizer: Bool {
        EqualizerSettings.shared.setup.showsVisualizer && !isLive && !reduceMotion
    }

    private var isBoosted: Bool { EqualizerSettings.shared.setup.booster.isActive && !isLive }

    /// A station goes to the favourite stations, not to the liked songs.
    private var isFavorite: Bool {
        if let track = player.track, track.isLive { return RadioStore.shared.isFavorite(track) }
        return player.isFavorite
    }

    var body: some View {
        @Bindable var player = player
        GeometryReader { proxy in
            // The visualizer takes its height from the cover.
            let artworkSize = min(proxy.size.width - 32, proxy.size.height * (showsVisualizer ? 0.38 : 0.46))
            VStack(spacing: 0) {
                header
                Spacer(minLength: 12)
                artwork(size: artworkSize)
                if showsVisualizer {
                    SoundVisualizer(isPlaying: player.isPlaying)
                        .frame(height: 40)
                        .padding(.horizontal, 24)
                        .padding(.top, 12)
                }
                Spacer(minLength: 16)
                VStack(spacing: dynamicTypeSize.isAccessibilitySize ? 16 : 24) {
                    titleRow
                    if isLive {
                        LiveBadge(isPlaying: player.isPlaying)
                    } else {
                        VStack(spacing: 0) {
                            ThemeScrubber()
                            PlaybackTimes()
                        }
                    }
                    transportControls
                    secondaryControls
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background { PlayerBackground(isBoosted: isBoosted) }
        .preferredColorScheme(appearance.playerBackground.forcesDarkScheme ? .dark : nil)
        .tint(appearance.playerBackground.forcesDarkScheme ? .white : appearance.resolvedAccent)
        .offset(y: dragOffset)
        .gesture(dismissGesture)
        .sheet(item: $artistRoute) { ArtistSheet(route: $0).meloEnvironment(environment) }
        .fullScreenCover(isPresented: $isShowingLyrics) {
            LyricsView().meloEnvironment(environment)
        }
        .fullScreenCover(isPresented: $isShowingRave) {
            RaveView().meloEnvironment(environment)
        }
        .sheet(isPresented: $isShowingSound) {
            soundSheet.meloEnvironment(environment)
        }
        .sheet(isPresented: $player.isQueuePresented) {
            QueueView().meloEnvironment(environment)
        }
        .sheet(isPresented: $isChoosingSleepTimer) {
            SleepTimerSheet(service: environment.player).meloEnvironment(environment)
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
                Text("En lecture")
                    .font(.melo(.footnote, weight: .bold))
                    .foregroundStyle(.secondary)
                if let album = player.track?.albumTitle {
                    Text(album).font(.caption).lineLimit(1)
                }
            }
            Spacer()
            Menu {
                if let url = player.track?.shareURL {
                    ShareLink(item: url) {
                        Label("Partager", systemImage: "square.and.arrow.up")
                    }
                }
                SleepTimerMenu(service: player.service) { isChoosingSleepTimer = true }
                if player.track?.isDownloadable == true { clipToggle }
                if !isLive { soundMenuItems }
                if let track = player.track, !track.isLocal, !track.isLive {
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

    /// Same setting as in Réglages > Lecture.
    private var clipToggle: some View {
        @Bindable var playback = environment.playback
        return Toggle(isOn: $playback.showsVideoClips) {
            Label(clipText("Clip vidéo"), systemImage: "play.rectangle")
        }
    }

    @ViewBuilder private var soundMenuItems: some View {
        @Bindable var sound = EqualizerSettings.shared
        Button { isShowingSound = true } label: {
            Label(L("Égaliseur et booster"), systemImage: "slider.horizontal.3")
        }
        if !reduceMotion {
            Toggle(isOn: $sound.setup.showsVisualizer) {
                Label(L("Visualiseur"), systemImage: "waveform")
            }
            Button {
                // The rave mode needs the measures of the visualizer. It stays on afterwards:
                // switching it off could cut the sound for a moment.
                sound.setup.showsVisualizer = true
                isShowingRave = true
            } label: {
                Label(V("Mode rave"), systemImage: "light.beacon.max")
            }
        }
    }

    private var soundSheet: some View {
        NavigationStack {
            EqualizerView()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("OK") { isShowingSound = false } }
                }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func artwork(size: CGFloat) -> some View {
        let swap: AnyTransition = reduceMotion ? .opacity : .trackSwap(Theme.skin.stage, forward: isGoingForward)
        return ClipStage(size: size) {
            ZStack {
                KickPulse(isRunning: showsVisualizer && player.isPlaying) { PlayerStage(size: size) }
                    .id(player.track?.id)
                    .transition(swap)
            }
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? .default : .spring(response: 0.55, dampingFraction: 0.85), value: player.track?.id)
        .offset(x: swipe)
        .rotationEffect(.degrees(Double(swipe) / 40))
        .contentShape(Rectangle())
        .gesture(swapGesture)
        .accessibilityAction(named: Text("Suivant")) { goNext() }
        .accessibilityAction(named: Text("Précédent")) { goPrevious() }
    }

    private var swapGesture: some Gesture {
        DragGesture(minimumDistance: 30)
            .onChanged { value in
                let width = value.translation.width
                guard abs(width) > abs(value.translation.height) else { return }
                isGoingForward = width < 0
                // Harder to pull when there is nothing after.
                swipe = width < 0 && !player.canGoNext ? width * 0.2 : width
            }
            .onEnded { value in
                let width = value.translation.width
                if abs(width) > abs(value.translation.height) {
                    if width < -60, player.canGoNext { player.next() }
                    if width > 60 { player.previous() }
                }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { swipe = 0 }
            }
    }

    private func goNext() { change(forward: true) { player.next() } }
    private func goPrevious() { change(forward: false) { player.previous() } }

    /// The direction is drawn first: the cover that leaves keeps the last transition it was given.
    private func change(forward: Bool, _ action: @escaping @MainActor () -> Void) {
        guard isGoingForward != forward else { return action() }
        isGoingForward = forward
        Task { @MainActor in action() }
    }

    private var titleRow: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(player.track?.title ?? "")
                    .meloHeading(.title2)
                    .lineLimit(2)
                if isLive {
                    artistName
                } else {
                    Button { artistRoute = player.track.flatMap { ArtistRoute($0) } } label: { artistName }
                        .buttonStyle(.plain)
                        .accessibilityHint(Text("Ouvre la page de l'artiste"))
                }
                if let error = player.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            Button { toggleFavorite() } label: {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.title2)
                    .foregroundStyle(isFavorite ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .symbolEffect(.bounce, value: isFavorite)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(Text(isFavorite ? "Retirer des favoris" : "Ajouter aux favoris"))
            .meloHaptic(isFavorite, enabled: appearance.hapticsEnabled)
        }
    }

    private var artistName: some View {
        Text(player.track?.artistName ?? "")
            .font(.melo(.title3))
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }

    private func toggleFavorite() {
        if let track = player.track, track.isLive {
            RadioStore.shared.toggle(track)
            player.service.refreshLikeState()
        } else {
            player.toggleFavorite()
        }
    }

    private var transportControls: some View {
        HStack {
            Button { goPrevious() } label: {
                Image(systemName: "backward.fill").font(.system(size: 30))
                    .frame(width: 64, height: 64)
            }
            .accessibilityLabel(Text("Précédent"))
            Spacer()
            Button { player.togglePlayPause() } label: {
                ZStack {
                    // Same look as BigPlayButton.
                    Theme.skin.playShape.fill(Palette.accentDeep).frame(width: 76, height: 76)
                        .shadow(color: isBoosted ? Palette.accentDeep.opacity(0.85) : .clear, radius: 18)
                    if player.isLoading && !player.isPlaying {
                        ProgressView().tint(Palette.onAccent).controlSize(.large)
                    } else {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(Palette.onAccent)
                            .contentTransition(.symbolEffect(.replace))
                            .offset(x: player.isPlaying ? 0 : 2)
                    }
                }
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel(Text(player.isPlaying ? "Pause" : "Lecture"))
            .meloHaptic(player.isPlaying, enabled: appearance.hapticsEnabled)
            Spacer()
            Button { goNext() } label: {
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
        HStack(spacing: 0) {
            if !isLive {
                toggleButton(symbol: "shuffle", isOn: player.isShuffled,
                             label: player.isShuffled ? "Lecture aléatoire activée" : "Lecture aléatoire désactivée") {
                    player.toggleShuffle()
                }
                Spacer()
                boosterButton
                Spacer()
            }
            AirPlayButton()
                .frame(width: 44, height: 44)
                .accessibilityLabel(Text("AirPlay"))
            Spacer()
            if !isLive {
                Button { isShowingLyrics = true } label: {
                    Image(systemName: "quote.bubble")
                        .font(.title3)
                        .frame(width: 44, height: 44)
                }
                .foregroundStyle(.secondary)
                .accessibilityLabel(Text("Paroles"))
                Spacer()
            }
            Button { player.isQueuePresented = true } label: {
                Image(systemName: "list.bullet")
                    .font(.title3)
                    .frame(width: 44, height: 44)
            }
            .foregroundStyle(.secondary)
            .accessibilityLabel(Text("File d'attente"))
            if !isLive {
                Spacer()
                toggleButton(symbol: player.repeatMode.systemImage, isOn: player.repeatMode != .off,
                             label: player.repeatMode.accessibilityLabel) {
                    player.cycleRepeat()
                }
            }
        }
        .padding(.horizontal, isLive ? 48 : 0)
    }

    /// The levels are set in the sheet of the "…" menu.
    private var boosterButton: some View {
        let isOn = EqualizerSettings.shared.setup.booster.isEnabled
        let label = isOn
            ? LocalizedStringResource("Booster activé", table: "Extras")
            : LocalizedStringResource("Booster désactivé", table: "Extras")
        return toggleButton(symbol: isOn ? "bolt.fill" : "bolt", isOn: isOn, label: label) {
            EqualizerSettings.shared.setup.booster.toggle()
        }
        .symbolEffect(.pulse, options: .repeating, isActive: isBoosted && player.isPlaying && !reduceMotion)
    }

    private func toggleButton(symbol: String, isOn: Bool, label: LocalizedStringResource,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title3.weight(isOn ? .bold : .regular))
                .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .frame(width: 44, height: 44)
                .background {
                    if isOn { Theme.skin.controlShape.fill(Color.primary.opacity(0.14)) }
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

/// Elapsed and remaining time. `ThemeScrubber` handles seeking.
private struct PlaybackTimes: View {
    @Environment(PlayerViewModel.self) private var player

    var body: some View {
        HStack {
            Text(player.elapsedText)
            Spacer()
            Text(player.remainingText)
        }
        .font(.melo(.footnote, weight: .semibold))
        .monospacedDigit()
        .foregroundStyle(.secondary)
        .accessibilityHidden(true) // already spoken by the seek bar
    }
}

/// Background following the user's style and the artwork color. Glows from the bottom with the booster.
private struct PlayerBackground: View {
    let isBoosted: Bool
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
            case .theme:
                ThemeBackground()
            case .plain:
                Palette.background
            }
            RadialGradient(colors: [Palette.accentDeep.opacity(0.42), .clear],
                           center: .bottom, startRadius: 0, endRadius: 520)
                .opacity(isBoosted ? 1 : 0)
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.6), value: appearance.playerColor)
        .animation(.easeInOut(duration: 0.4), value: isBoosted)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    FullPlayerView()
        .meloEnvironment(environment)
        .onAppear { environment.playerViewModel.play(PreviewData.tracks) }
}
