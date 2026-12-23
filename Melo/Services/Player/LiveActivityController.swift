import ActivityKit
import UIKit
import WidgetKit

/// Keeps the lock-screen Live Activity and the home-screen widgets in sync with playback.
/// Updates only when something visible changes (title, play/pause, a seek, the artwork).
@MainActor
final class LiveActivityController {
    private var activity: Activity<NowPlayingAttributes>?
    private var lastState: NowPlayingAttributes.ContentState?
    private var lastWidgetTrack: WidgetTrack?
    private var artworkTask: Task<Void, Never>?
    private var artworkTrackID: String?

    func update(track: Track?, isPlaying: Bool, elapsed: TimeInterval, duration: TimeInterval?) {
        guard let track else { end(); return }
        let startedAt = Date.now.addingTimeInterval(-elapsed)
        updateWidget(WidgetTrack(id: track.id, title: track.title, artist: track.artistName, isPlaying: isPlaying,
                                 updatedAt: .now, startedAt: startedAt, elapsed: elapsed, duration: duration))
        loadArtwork(for: track)

        let state = NowPlayingAttributes.ContentState(
            title: track.title, artist: track.artistName, isPlaying: isPlaying,
            startedAt: startedAt, elapsed: elapsed, duration: duration,
            artworkID: WidgetArtwork.exists(track.id) ? track.id : nil)
        guard Self.isMeaningfulChange(from: lastState, to: state) else { return }
        push(state)
    }

    func end() {
        lastState = nil
        artworkTask?.cancel()
        artworkTrackID = nil
        if var stopped = lastWidgetTrack, stopped.isPlaying {
            stopped.isPlaying = false
            updateWidget(stopped)
        }
        guard let activity else { return }
        self.activity = nil
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    /// Fills the "recently played" widget from the history the first time.
    func seedRecents(with tracks: [Track]) {
        guard WidgetRecent.load().isEmpty else { return }
        var seen = Set<String>()
        let unique = Array(tracks.filter { seen.insert($0.id).inserted }.prefix(WidgetRecent.limit))
        guard !unique.isEmpty else { return }
        WidgetRecent.save(unique.map(Self.recent))
        if WidgetTrack.load() == nil, let last = unique.first {
            WidgetTrack(id: last.id, title: last.title, artist: last.artistName, isPlaying: false,
                        updatedAt: .now, elapsed: 0, duration: last.duration).save()
        }
        Task {
            for track in unique { _ = await Self.storeArtwork(for: track) }
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// A drift of the timer under 2 s is not worth an update (the timer runs on its own).
    nonisolated static func isMeaningfulChange(from old: NowPlayingAttributes.ContentState?,
                                               to new: NowPlayingAttributes.ContentState) -> Bool {
        guard let old else { return true }
        if old.title != new.title || old.artist != new.artist || old.isPlaying != new.isPlaying
            || old.duration != new.duration || old.artworkID != new.artworkID {
            return true
        }
        return abs(old.startedAt.timeIntervalSince(new.startedAt)) > 2
    }

    // MARK: - Live Activity

    private func push(_ state: NowPlayingAttributes.ContentState) {
        lastState = state
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let content = ActivityContent(state: state, staleDate: nil)
        if let activity, activity.activityState == .active {
            Task { await activity.update(content) }
        } else if state.isPlaying {
            activity = try? Activity.request(attributes: NowPlayingAttributes(), content: content, pushType: nil)
        }
    }

    // MARK: - Widgets

    private func updateWidget(_ value: WidgetTrack) {
        guard Self.isVisibleChange(from: lastWidgetTrack, to: value) else { return }
        let playStateChanged = lastWidgetTrack?.isPlaying != value.isPlaying
        lastWidgetTrack = value
        value.save()
        // Only tracks that really play count as recent, not the ones skipped while loading.
        if value.isPlaying {
            let recents = WidgetRecent.load()
            if recents.first?.id != value.id {
                WidgetRecent.save(WidgetRecent.adding(
                    WidgetRecent(id: value.id, title: value.title, artist: value.artist), to: recents))
            }
        }
        WidgetCenter.shared.reloadAllTimelines()
        if playStateChanged { PlaybackControlKind.reload() }
    }

    nonisolated static func isVisibleChange(from old: WidgetTrack?, to new: WidgetTrack) -> Bool {
        guard let old else { return true }
        if old.id != new.id || old.isPlaying != new.isPlaying || old.duration != new.duration { return true }
        if new.isPlaying, let before = old.startedAt, let after = new.startedAt {
            return abs(before.timeIntervalSince(after)) > 2
        }
        return abs((old.elapsed ?? 0) - (new.elapsed ?? 0)) > 2
    }

    // MARK: - Artwork

    private func loadArtwork(for track: Track) {
        guard artworkTrackID != track.id else { return }
        artworkTrackID = track.id
        artworkTask?.cancel()
        artworkTask = Task { [weak self] in
            guard await Self.storeArtwork(for: track), !Task.isCancelled,
                  let self, self.artworkTrackID == track.id else { return }
            WidgetArtwork.prune(keeping: Set(WidgetRecent.load().map(\.id) + [track.id]))
            if var state = self.lastState, state.artworkID != track.id {
                state.artworkID = track.id
                self.push(state)
            }
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// Returns `true` when a new cover was written.
    private static func storeArtwork(for track: Track) async -> Bool {
        guard !WidgetArtwork.exists(track.id), let url = track.artworkURL,
              let image = try? await ImageLoader.shared.image(for: url),
              let data = squareJPEG(image) else { return false }
        return WidgetArtwork.save(data, id: track.id)
    }

    /// Widgets have little memory (about 30 MB): a cropped 400 px cover is enough.
    private static func squareJPEG(_ image: UIImage, side: CGFloat = 400) -> Data? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let scale = max(side / image.size.width, side / image.size.height)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
            .jpegData(withCompressionQuality: 0.85) { _ in
                image.draw(in: CGRect(x: (side - size.width) / 2, y: (side - size.height) / 2,
                                      width: size.width, height: size.height))
            }
    }

    private static func recent(_ track: Track) -> WidgetRecent {
        WidgetRecent(id: track.id, title: track.title, artist: track.artistName)
    }
}
