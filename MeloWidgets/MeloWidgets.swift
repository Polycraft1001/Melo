import ActivityKit
import SwiftUI
import WidgetKit

@main
struct MeloWidgetsBundle: WidgetBundle {
    var body: some Widget {
        NowPlayingWidget()
        RecentsWidget()
        NowPlayingLiveActivity()
        if #available(iOS 18.0, *) {
            PlaybackControl()
        }
    }
}

// MARK: - Live Activity (lock screen + Dynamic Island)

struct NowPlayingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NowPlayingAttributes.self) { context in
            LockScreenView(state: context.state, skin: .current)
                .padding(16)
                .activityBackgroundTint(WidgetSkin.current.background)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let skin = WidgetSkin.current
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    WidgetCover(id: state.artworkID, side: 52, skin: skin)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Image(systemName: state.isPlaying ? "waveform" : "pause")
                        .font(.title3).foregroundStyle(skin.accent)
                        .accessibilityHidden(true)
                }
                DynamicIslandExpandedRegion(.center) {
                    TrackTitles(state: state, skin: skin).frame(maxWidth: .infinity, alignment: .leading)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        StateProgress(state: state, skin: skin)
                        TransportControls(isPlaying: state.isPlaying, skin: skin)
                    }
                }
            } compactLeading: {
                WidgetCover(id: state.artworkID, side: 24, skin: skin)
            } compactTrailing: {
                Image(systemName: state.isPlaying ? "waveform" : "pause.fill").foregroundStyle(skin.accent)
            } minimal: {
                Image(systemName: "waveform").foregroundStyle(skin.accent)
            }
            .keylineTint(skin.accent)
        }
    }
}

private struct LockScreenView: View {
    let state: NowPlayingAttributes.ContentState
    let skin: WidgetSkin

    var body: some View {
        HStack(spacing: 14) {
            WidgetCover(id: state.artworkID, side: 76, skin: skin)
            VStack(alignment: .leading, spacing: 8) {
                TrackTitles(state: state, skin: skin)
                StateProgress(state: state, skin: skin)
                TransportControls(isPlaying: state.isPlaying, skin: skin, side: 30).frame(maxWidth: .infinity)
            }
        }
    }
}

private struct TrackTitles: View {
    let state: NowPlayingAttributes.ContentState
    let skin: WidgetSkin

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(state.title).font(skin.font(16, skin.titleWeight)).foregroundStyle(.white)
            Text(state.artist).font(skin.font(13)).foregroundStyle(skin.secondary)
        }
        .lineLimit(1)
    }
}

private struct StateProgress: View {
    let state: NowPlayingAttributes.ContentState
    let skin: WidgetSkin

    var body: some View {
        PlaybackProgress(isPlaying: state.isPlaying, startedAt: state.startedAt,
                         elapsed: state.elapsed, duration: state.duration, tint: skin.accent)
    }
}
