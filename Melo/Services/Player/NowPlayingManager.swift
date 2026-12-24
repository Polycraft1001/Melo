import MediaPlayer
import UIKit

/// Publishes the current track to the lock screen, Control Center, AirPods, CarPlay…
@MainActor
final class NowPlayingManager {
    private let center = MPNowPlayingInfoCenter.default()
    private var info: [String: Any] = [:]
    private var artworkTask: Task<Void, Never>?
    private var artworkTrackID: String?
    private let imageLoader: ImageLoader

    init(imageLoader: ImageLoader) {
        self.imageLoader = imageLoader
    }

    /// Full update when the track changes.
    func setTrack(_ track: Track, duration: TimeInterval?) {
        info = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artistName,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: 0.0,
            MPNowPlayingInfoPropertyPlaybackRate: 0.0,
            MPNowPlayingInfoPropertyIsLiveStream: track.isLive,
        ]
        if let album = track.albumTitle { info[MPMediaItemPropertyAlbumTitle] = album }
        if let duration = duration ?? track.duration { info[MPMediaItemPropertyPlaybackDuration] = duration }
        center.nowPlayingInfo = info
        loadArtwork(for: track)
    }

    /// Cheap update (play/pause, seek, speed, real duration known). The system extrapolates
    /// the elapsed time from the rate, so this is not needed every second.
    func updatePlayback(elapsed: TimeInterval, duration: TimeInterval?, isPlaying: Bool, speed: Double = 1) {
        guard !info.isEmpty else { return }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = elapsed
        info[MPNowPlayingInfoPropertyDefaultPlaybackRate] = speed
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? speed : 0.0
        if let duration, duration.isFinite, duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        center.nowPlayingInfo = info
        center.playbackState = isPlaying ? .playing : .paused
    }

    func clear() {
        artworkTask?.cancel()
        info = [:]
        artworkTrackID = nil
        center.nowPlayingInfo = nil
        center.playbackState = .stopped
    }

    private func loadArtwork(for track: Track) {
        artworkTask?.cancel()
        artworkTrackID = track.id
        guard let url = track.artworkURL else { return }
        artworkTask = Task { [weak self, imageLoader] in
            guard let image = try? await imageLoader.image(for: url), !Task.isCancelled else { return }
            guard let self, self.artworkTrackID == track.id else { return }
            self.info[MPMediaItemPropertyArtwork] = Self.artwork(for: image)
            self.center.nowPlayingInfo = self.info
        }
    }

    /// The request handler can be called off the main thread: it must not touch actor state.
    nonisolated private static func artwork(for image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }
}
