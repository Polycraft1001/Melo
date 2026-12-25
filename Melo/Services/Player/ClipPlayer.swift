import AVFoundation
import Observation

/// Plays the picture of a clip, always muted, and keeps it at the position of the song.
///
/// The sound still comes from `PlayerService`: the equalizer, the fades, the downloads and
/// the lock screen work as usual, and the music goes on when the clip cannot be shown.
@MainActor
@Observable
final class ClipPlayer {
    private(set) var player: AVPlayer?
    private(set) var isReady = false
    /// The song is longer than its clip.
    private(set) var hasEnded = false

    var isVisible: Bool { isReady && !hasEnded }

    @ObservationIgnored private var statusObservation: NSKeyValueObservation?
    @ObservationIgnored private var isSeeking = false
    @ObservationIgnored private var lastSeek = Date.distantPast

    func load(_ track: Track, source: any MusicSourceService) async {
        unload()
        guard let url = try? await ClipFinder.shared.manifest(for: track, source: source),
              !Task.isCancelled else { return }
        let item = AVPlayerItem(url: url)
        // The clip is shown in a small frame: no need for more.
        item.preferredMaximumResolution = CGSize(width: 1280, height: 720)
        item.preferredPeakBitRateForExpensiveNetworks = 1_500_000
        statusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            let status = item.status
            let itemID = ObjectIdentifier(item)
            Task { @MainActor in
                guard let self, self.player?.currentItem.map(ObjectIdentifier.init) == itemID else { return }
                self.isReady = status == .readyToPlay
            }
        }
        let player = AVPlayer(playerItem: item)
        player.isMuted = true
        player.allowsExternalPlayback = false
        player.appliesMediaSelectionCriteriaAutomatically = false // no subtitles
        player.audiovisualBackgroundPlaybackPolicy = .pauses
        player.actionAtItemEnd = .pause
        self.player = player
    }

    func unload() {
        statusObservation = nil
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil
        isReady = false
        hasEnded = false
        isSeeking = false
        lastSeek = .distantPast
    }

    /// Called at each tick of the song, and when it is paused or resumed.
    func sync(to time: TimeInterval, isPlaying: Bool, speed: Double) {
        guard isReady, let player, let item = player.currentItem else { return }
        let length = item.duration.seconds
        let isOver = length.isFinite && time >= length - 0.3
        if hasEnded != isOver { hasEnded = isOver }
        guard !isOver else { return player.pause() }

        let drift = time - player.currentTime().seconds
        if !isSeeking, Self.needsSeek(drift: drift, sinceLastSeek: Date.now.timeIntervalSince(lastSeek)) {
            isSeeking = true
            lastSeek = .now
            // The song goes on while the clip is seeking.
            let target = CMTime(seconds: time + (isPlaying ? 0.2 : 0), preferredTimescale: 600)
            let tolerance = CMTime(seconds: 0.1, preferredTimescale: 600)
            player.seek(to: target, toleranceBefore: tolerance, toleranceAfter: tolerance) { [weak self] _ in
                Task { @MainActor in self?.isSeeking = false }
            }
        }
        let rate: Float = isPlaying ? Float(speed) : 0
        if player.rate != rate { player.rate = rate }
    }

    /// Small gaps are corrected at most every 3 seconds, so that a slow network does not make
    /// the picture jump all the time. A large gap means that the user moved in the song.
    nonisolated static func needsSeek(drift: TimeInterval, sinceLastSeek: TimeInterval) -> Bool {
        abs(drift) > 3 || (abs(drift) > 0.5 && sinceLastSeek > 3)
    }
}
