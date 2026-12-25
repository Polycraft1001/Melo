import AVFoundation
import SwiftUI

/// Text of the `Clips` catalogue. The French text is the key, as in the main catalogue.
func clipText(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "Clips")
}

/// Shows the clip of the current track instead of the cover, when it is wanted and found.
struct ClipStage<Cover: View>: View {
    let size: CGFloat
    @ViewBuilder let cover: Cover

    @Environment(AppEnvironment.self) private var environment
    @Environment(PlayerViewModel.self) private var player
    @State private var clip = ClipPlayer()

    /// Track whose clip is wanted. Files, servers and stations have none.
    private var wantedTrack: Track? {
        guard environment.playback.showsVideoClips, let track = player.track, track.isDownloadable else { return nil }
        return track
    }

    var body: some View {
        ZStack {
            if clip.isVisible, wantedTrack != nil, let video = clip.player {
                ClipSurface(player: video)
                    .frame(width: size, height: size * 9 / 16)
                    .background(Color.black)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(color: .black.opacity(0.35), radius: 16, y: 8)
                    .accessibilityElement()
                    .accessibilityLabel(Text(clipText("Clip vidéo")))
                    .transition(.opacity)
            } else {
                cover.transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: clip.isVisible)
        .background {
            if wantedTrack != nil { ClipClock(clip: clip) }
        }
        .task(id: wantedTrack?.id) {
            if let track = wantedTrack {
                await clip.load(track, source: environment.source)
            } else {
                clip.unload()
            }
        }
        .onDisappear { clip.unload() }
    }
}

/// Invisible. Apart, so that the ticks of the song do not redraw the stage.
private struct ClipClock: View {
    let clip: ClipPlayer

    @Environment(PlayerViewModel.self) private var player
    @Environment(PlaybackSettings.self) private var playback
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Color.clear
            .onChange(of: player.service.currentTime) { sync() }
            .onChange(of: player.isPlaying) { sync() }
            .onChange(of: clip.isReady) { sync() }
            .onChange(of: scenePhase) { sync() }
            .accessibilityHidden(true)
    }

    private func sync() {
        clip.sync(to: player.service.currentTime, isPlaying: player.isPlaying && scenePhase != .background,
                  speed: playback.speed)
    }
}

private struct ClipSurface: UIViewRepresentable {
    let player: AVPlayer

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer? { layer as? AVPlayerLayer }
    }

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        // The gestures of the cover (swipe) must still work.
        view.isUserInteractionEnabled = false
        view.playerLayer?.videoGravity = .resizeAspect
        view.playerLayer?.player = player
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {
        if view.playerLayer?.player !== player { view.playerLayer?.player = player }
    }

    static func dismantleUIView(_ view: PlayerView, coordinator: ()) {
        view.playerLayer?.player = nil
    }
}
