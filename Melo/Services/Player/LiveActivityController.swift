import ActivityKit
import Foundation
import WidgetKit

/// Keeps the lock-screen Live Activity and the home-screen widget in sync with playback.
/// Updates only when something visible changes (title, play/pause, a seek).
@MainActor
final class LiveActivityController {
    private var activity: Activity<NowPlayingAttributes>?
    private var lastState: NowPlayingAttributes.ContentState?
    private var lastWidgetTrack: WidgetTrack?

    func update(track: Track?, isPlaying: Bool, elapsed: TimeInterval, duration: TimeInterval?) {
        guard let track else { end(); return }
 updateWidget(track: track, isPlaying: isPlaying)

        let state = NowPlayingAttributes.ContentState(
     title: track.title, artist: track.artistName, isPlaying: isPlaying,
            startedAt: Date.now.addingTimeInterval(-elapsed), elapsed: elapsed, duration: duration)
        guard Self.isMeaningfulChange(from: lastState, to: state) else { return }
        lastState = state

        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
 let content = ActivityContent(state: state, staleDate: nil)
 if let activity, activity.activityState == .active {
     Task { await activity.update(content) }
        } else if isPlaying {
     activity = try? Activity.request(attributes: NowPlayingAttributes(), content: content, pushType: nil)
        }
    }

    func end() {
        lastState = nil
        guard let activity else { return }
        self.activity = nil
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    /// A drift of the timer under 2 s is not worth an update (the timer runs on its own).
    nonisolated static func isMeaningfulChange(from old: NowPlayingAttributes.ContentState?,
     to new: NowPlayingAttributes.ContentState) -> Bool {
 guard let old else { return true }
        if old.title != new.title || old.artist != new.artist || old.isPlaying != new.isPlaying || old.duration != new.duration {
     return true
        }
        return abs(old.startedAt.timeIntervalSince(new.startedAt)) > 2
    }

    private func updateWidget(track: Track, isPlaying: Bool) {
 let value = WidgetTrack(id: track.id, title: track.title, artist: track.artistName, isPlaying: isPlaying, updatedAt: .now)
        guard lastWidgetTrack?.id != value.id || lastWidgetTrack?.isPlaying != value.isPlaying else { return }
        lastWidgetTrack = value
        value.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
