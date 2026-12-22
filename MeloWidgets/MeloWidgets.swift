import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct MeloWidgetsBundle: WidgetBundle {
    var body: some Widget {
        NowPlayingWidget()
        NowPlayingLiveActivity()
    }
}

// MARK: - Palette (terminal style, same values as the app)

private enum WidgetPalette {
    static let background = Color(red: 11 / 255, green: 12 / 255, blue: 16 / 255)
    static let accent = Color(red: 1, green: 59 / 255, blue: 59 / 255)
    static let secondary = Color.white.opacity(0.6)
}

// MARK: - Home-screen widget

struct NowPlayingEntry: TimelineEntry {
    let date: Date
    let track: WidgetTrack?
}

struct NowPlayingProvider: TimelineProvider {
    func placeholder(in context: Context) -> NowPlayingEntry {
        NowPlayingEntry(date: .now, track: WidgetTrack(id: "", title: "One More Time", artist: "Daft Punk", isPlaying: true, updatedAt: .now))
    }

    func getSnapshot(in context: Context, completion: @escaping (NowPlayingEntry) -> Void) {
        completion(NowPlayingEntry(date: .now, track: WidgetTrack.load() ?? placeholder(in: context).track))
    }

    /// The app reloads the timelines when the track changes: no periodic refresh needed.
    func getTimeline(in context: Context, completion: @escaping (Timeline<NowPlayingEntry>) -> Void) {
        completion(Timeline(entries: [NowPlayingEntry(date: .now, track: WidgetTrack.load())], policy: .never))
    }
}

struct NowPlayingWidget: Widget {
    var body: some WidgetConfiguration {
 StaticConfiguration(kind: "MeloNowPlaying", provider: NowPlayingProvider()) { entry in
     NowPlayingWidgetView(entry: entry)
  .containerBackground(WidgetPalette.background, for: .widget)
 }
        .configurationDisplayName("Melo")
 .description("Le titre en cours ou le dernier écouté.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct NowPlayingWidgetView: View {
    let entry: NowPlayingEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
     Text(entry.track?.isPlaying == true ? "// EN LECTURE" : "// DERNIER TITRE")
         .font(.system(.caption2, design: .monospaced).weight(.bold))
         .foregroundStyle(WidgetPalette.accent)
     Spacer(minLength: 0)
     if let track = entry.track {
         Text(track.title).font(.headline).foregroundStyle(.white).lineLimit(2)
  Text(track.artist).font(.system(.caption, design: .monospaced)).foregroundStyle(WidgetPalette.secondary).lineLimit(1)
            } else {
         Text("Rien écouté pour l'instant").font(.subheadline).foregroundStyle(WidgetPalette.secondary)
     }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Live Activity (lock screen + Dynamic Island)

struct NowPlayingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NowPlayingAttributes.self) { context in
     LockScreenView(state: context.state)
  .padding(16)
  .activityBackgroundTint(WidgetPalette.background)
         .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
     DynamicIsland {
         DynamicIslandExpandedRegion(.leading) {
      Image(systemName: "waveform").foregroundStyle(WidgetPalette.accent).font(.title2)
         }
  DynamicIslandExpandedRegion(.trailing) { Controls(isPlaying: context.state.isPlaying) }
  DynamicIslandExpandedRegion(.center) {
      VStack(alignment: .leading, spacing: 2) {
   Text(context.state.title).font(.headline).lineLimit(1)
          Text(context.state.artist).font(.caption).foregroundStyle(WidgetPalette.secondary).lineLimit(1)
      }
  }
  DynamicIslandExpandedRegion(.bottom) { Progress(state: context.state) }
     } compactLeading: {
         Image(systemName: "waveform").foregroundStyle(WidgetPalette.accent)
     } compactTrailing: {
         Image(systemName: context.state.isPlaying ? "pause.fill" : "play.fill").foregroundStyle(WidgetPalette.accent)
            } minimal: {
  Image(systemName: "waveform").foregroundStyle(WidgetPalette.accent)
     }
     .keylineTint(WidgetPalette.accent)
        }
    }
}

private struct LockScreenView: View {
    let state: NowPlayingAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
     HStack(spacing: 12) {
  Image(systemName: "waveform").font(.title2).foregroundStyle(WidgetPalette.accent)
         VStack(alignment: .leading, spacing: 2) {
      Text(state.title).font(.headline).foregroundStyle(.white).lineLimit(1)
      Text(state.artist).font(.system(.caption, design: .monospaced)).foregroundStyle(WidgetPalette.secondary).lineLimit(1)
  }
         Spacer(minLength: 0)
  Controls(isPlaying: state.isPlaying)
     }
     Progress(state: state)
 }
    }
}

private struct Controls: View {
    let isPlaying: Bool

    var body: some View {
        HStack(spacing: 14) {
     Button(intent: TogglePlayPauseIntent()) {
  Image(systemName: isPlaying ? "pause.fill" : "play.fill")
            }
     Button(intent: NextTrackIntent()) {
         Image(systemName: "forward.fill")
     }
 }
        .buttonStyle(.plain)
 .font(.title3)
        .foregroundStyle(.white)
    }
}

private struct Progress: View {
    let state: NowPlayingAttributes.ContentState

    var body: some View {
 if let duration = state.duration, duration > 0 {
            if state.isPlaying {
  // Moves on its own until the end of the track.
         ProgressView(timerInterval: state.startedAt...state.startedAt.addingTimeInterval(duration), countsDown: false) {
      EmptyView()
         } currentValueLabel: {
      EmptyView()
  }
  .tint(WidgetPalette.accent)
            } else {
         ProgressView(value: min(state.elapsed, duration), total: duration).tint(WidgetPalette.accent)
            }
        }
    }
}
