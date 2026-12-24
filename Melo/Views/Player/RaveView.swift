import SwiftUI

/// Full screen, sideways: giant visualizer, title that hits with the kicks, dots exploding on the drops.
/// The app only supports portrait: the drawing itself is turned, whatever the rotation lock.
struct RaveView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var motion = RaveMotion()
    @State private var showsControls = true

    var body: some View {
        GeometryReader { proxy in
            stage(CGSize(width: proxy.size.height, height: proxy.size.width))
                .frame(width: proxy.size.height, height: proxy.size.width)
                .rotationEffect(.degrees(90))
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .ignoresSafeArea()
        .background(Color.black.ignoresSafeArea())
        .tint(Palette.accentDeep)
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        // Hides the buttons after a while. A tap brings them back.
        .task(id: showsControls) {
            guard showsControls else { return }
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation { showsControls = false }
        }
    }

    private func stage(_ size: CGSize) -> some View {
        // Read here, not in the timeline, so that changes are observed.
        let word = GiantWord.headline(title: player.track?.title ?? "", artist: player.track?.artistName ?? "")
        let kind = Theme.skin.scrubber
        let first = Palette.accentDeep, second = Palette.second
        let isPlaying = player.isPlaying
        return ZStack {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !isPlaying)) { timeline in
                let frame = isPlaying ? motion.frame(at: timeline.date) : RaveMotion.Frame()
                ZStack {
                    RadialGradient(colors: [first.opacity(0.16 + 0.22 * frame.burst), .clear],
                                   center: .center, startRadius: 0, endRadius: size.width * 0.55)
                    HalftoneBurst(color: first)
                        .frame(width: size.height, height: size.height)
                        .scaleEffect(0.6 + 2.2 * (1 - frame.burst))
                        .opacity(0.55 * frame.burst)
                    GiantWord(word: word, color: .white)
                        .frame(width: size.width * 0.74, height: size.height * 0.5)
                        .scaleEffect(1 + 0.12 * frame.kick)
                        .offset(y: -size.height * 0.1)
                    Canvas { context, canvas in
                        VisualizerArt.draw(kind, levels: frame.levels, in: context, size: canvas, second: second)
                    }
                    .frame(width: size.width * 0.84, height: size.height * 0.32)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 24)
                }
            }
            .accessibilityHidden(true)
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { withAnimation { showsControls.toggle() } }
                .accessibilityHidden(true)
            controls
        }
        .clipped()
    }

    private var controls: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(player.track?.title ?? "").font(.headline)
                Text(player.track?.artistName ?? "").font(.caption).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer()
            control("backward.fill", label: "Précédent") { player.previous() }
            control(player.isPlaying ? "pause.fill" : "play.fill", label: player.isPlaying ? "Pause" : "Lecture") {
                player.togglePlayPause()
            }
            control("forward.fill", label: "Suivant") { player.next() }
                .disabled(!player.canGoNext)
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.title3.weight(.bold)).frame(width: 48, height: 48)
            }
            .accessibilityLabel(Text(verbatim: V("Quitter le mode rave")))
        }
        .foregroundStyle(.white)
        // Away from the camera and the rounded corners.
        .padding(.horizontal, 64)
        .padding(.top, 14)
        .frame(maxHeight: .infinity, alignment: .top)
        .opacity(showsControls ? 1 : 0)
        .allowsHitTesting(showsControls)
    }

    private func control(_ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.title3).frame(width: 48, height: 48)
        }
        .accessibilityLabel(Text(label))
    }
}

#Preview {
    RaveView().meloEnvironment(AppEnvironment.preview())
}
