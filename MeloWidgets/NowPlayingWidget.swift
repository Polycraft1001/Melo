import SwiftUI
import WidgetKit

struct NowPlayingEntry: TimelineEntry {
    let date: Date
    let track: WidgetTrack?
    var recents: [WidgetRecent] = []

    static let sample = NowPlayingEntry(
        date: .now,
        track: WidgetTrack(id: "", title: "One More Time", artist: "Daft Punk", isPlaying: true, updatedAt: .now,
      startedAt: .now.addingTimeInterval(-95), elapsed: 95, duration: 320),
 recents: [
     WidgetRecent(id: "1", title: "Midnight City", artist: "M83"),
     WidgetRecent(id: "2", title: "La femme d'argent", artist: "Air"),
     WidgetRecent(id: "3", title: "D.A.N.C.E.", artist: "Justice"),
     WidgetRecent(id: "4", title: "Nightcall", artist: "Kavinsky"),
 ])
}

struct NowPlayingProvider: TimelineProvider {
    func placeholder(in context: Context) -> NowPlayingEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (NowPlayingEntry) -> Void) {
        let entry = current()
 completion(context.isPreview && entry.track == nil ? .sample : entry)
    }

    /// The app reloads the timelines on each change. The second entry only covers an app closed
    /// while playing: the widget stops saying "En lecture" once the track is over.
    func getTimeline(in context: Context, completion: @escaping (Timeline<NowPlayingEntry>) -> Void) {
        let entry = current()
        var entries = [entry]
        if var track = entry.track, track.isPlaying, let start = track.startedAt, let duration = track.duration {
     track.isPlaying = false
     track.elapsed = 0
     let end = max(start.addingTimeInterval(duration + 10), entry.date.addingTimeInterval(1))
     entries.append(NowPlayingEntry(date: end, track: track, recents: entry.recents))
        }
        completion(Timeline(entries: entries, policy: .never))
    }

    private func current() -> NowPlayingEntry {
        NowPlayingEntry(date: .now, track: WidgetTrack.load(), recents: WidgetRecent.load())
    }
}

struct NowPlayingWidget: Widget {
    var body: some WidgetConfiguration {
 StaticConfiguration(kind: "MeloNowPlaying", provider: NowPlayingProvider()) { entry in
     NowPlayingWidgetView(entry: entry)
        }
        .configurationDisplayName("En lecture")
        .description("Le titre en cours, sa pochette et les commandes de lecture.")
 .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
       .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct NowPlayingWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NowPlayingEntry

    private var skin: WidgetSkin { .current }

    var body: some View {
        switch family {
        case .accessoryCircular, .accessoryRectangular, .accessoryInline:
     LockScreenAccessory(track: entry.track, family: family)
  .containerBackground(.clear, for: .widget)
        case .systemSmall:
     SmallPlayer(track: entry.track, skin: skin)
         .containerBackground(for: .widget) { SmallBackground(id: entry.track?.id, skin: skin) }
        case .systemLarge:
     LargePlayer(entry: entry, skin: skin)
  .containerBackground(for: .widget) { WidgetBackdrop(skin: skin) }
        default:
     PlayerRow(track: entry.track, skin: skin)
         .containerBackground(for: .widget) { WidgetBackdrop(skin: skin) }
 }
    }
}

// MARK: - Home screen

private struct StatusLabel: View {
    let isPlaying: Bool
    let skin: WidgetSkin

    var body: some View {
        Label {
     Text(isPlaying ? "En lecture" : "Dernier titre")
        } icon: {
            Image(systemName: isPlaying ? "waveform" : "clock")
 }
        .labelStyle(.titleAndIcon)
        .font(skin.font(11, .bold))
 .foregroundStyle(skin.accent)
        .lineLimit(1)
 .widgetAccentable()
    }
}

/// Full-bleed cover, darkened at the bottom to keep the text readable.
private struct SmallBackground: View {
    let id: String?
    let skin: WidgetSkin

    var body: some View {
        if let image = WidgetCover.image(for: id) {
     Color.clear
  .overlay { Image(uiImage: image).resizable().scaledToFill() }
         .clipped()
         .overlay {
      LinearGradient(stops: [
   .init(color: .black.opacity(0.5), location: 0),
   .init(color: .black.opacity(0.15), location: 0.35),
   .init(color: skin.background.opacity(0.95), location: 1),
      ], startPoint: .top, endPoint: .bottom)
         }
        } else {
     WidgetBackdrop(skin: skin)
        }
    }
}

private struct SmallPlayer: View {
    let track: WidgetTrack?
    let skin: WidgetSkin

    var body: some View {
 if let track {
     VStack(alignment: .leading, spacing: 3) {
         StatusLabel(isPlaying: track.isPlaying, skin: skin)
         Spacer(minLength: 0)
         HStack(alignment: .bottom, spacing: 8) {
      VStack(alignment: .leading, spacing: 2) {
   Text(track.title)
.font(skin.font(15, skin.titleWeight)).foregroundStyle(.white).lineLimit(2)
   Text(track.artist)
       .font(skin.font(12)).foregroundStyle(skin.secondary).lineLimit(1)
      }
      Spacer(minLength: 0)
      PlayButton(isPlaying: track.isPlaying, side: 34, skin: skin)
  }
     }
     .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
     EmptyPlayer(skin: skin)
        }
    }
}

/// Medium widget, also used at the top of the large one.
private struct PlayerRow: View {
    let track: WidgetTrack?
    let skin: WidgetSkin

    var body: some View {
        if let track {
     HStack(spacing: 14) {
         HeroCover(id: track.id, side: 112, skin: skin)
  VStack(alignment: .leading, spacing: 3) {
      StatusLabel(isPlaying: track.isPlaying, skin: skin)
      Text(track.title)
          .font(skin.font(17, skin.titleWeight)).foregroundStyle(.white)
   .lineLimit(1).minimumScaleFactor(0.8)
      Text(track.artist)
          .font(skin.font(13)).foregroundStyle(skin.secondary).lineLimit(1)
      Spacer(minLength: 2)
      PlaybackProgress(isPlaying: track.isPlaying, startedAt: track.startedAt,
  elapsed: track.elapsed ?? 0, duration: track.duration, tint: skin.accent)
      TransportControls(isPlaying: track.isPlaying, skin: skin)
          .frame(maxWidth: .infinity)
  }
     }
     .frame(maxWidth: .infinity, maxHeight: 122)
        } else {
     EmptyPlayer(skin: skin)
        }
    }
}

private struct LargePlayer: View {
    let entry: NowPlayingEntry
    let skin: WidgetSkin

    private var recents: [WidgetRecent] {
        Array(entry.recents.filter { $0.id != entry.track?.id }.prefix(3))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PlayerRow(track: entry.track, skin: skin)
     if !recents.isEmpty {
  Rectangle().fill(.white.opacity(0.12)).frame(height: 1)
         Text("Écoutés récemment").font(skin.font(12, .bold)).foregroundStyle(skin.accent)
  ForEach(recents) { recent in
      Button(intent: PlayTrackIntent(trackID: recent.id)) { row(recent) }
          .buttonStyle(.plain)
  }
     }
     Spacer(minLength: 0)
        }
    }

    private func row(_ recent: WidgetRecent) -> some View {
 HStack(spacing: 10) {
     WidgetCover(id: recent.id, side: 38, skin: skin)
     VStack(alignment: .leading, spacing: 1) {
         Text(recent.title).font(skin.font(14, .semibold)).foregroundStyle(.white)
         Text(recent.artist).font(skin.font(12)).foregroundStyle(skin.secondary)
     }
     .lineLimit(1)
     Spacer(minLength: 0)
     Image(systemName: "play.fill").font(.caption).foregroundStyle(skin.accent).accessibilityHidden(true)
        }
 .contentShape(Rectangle())
    }
}

struct EmptyPlayer: View {
    let skin: WidgetSkin

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
     Image(systemName: "music.note.list").font(.title2).foregroundStyle(skin.accent)
     Spacer(minLength: 0)
     Text("Rien écouté pour l'instant").font(skin.font(15, skin.titleWeight)).foregroundStyle(.white)
     Text("Lance un titre dans Melo").font(skin.font(12)).foregroundStyle(skin.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Lock screen

private struct LockScreenAccessory: View {
    let track: WidgetTrack?
    let family: WidgetFamily

    private var isPlaying: Bool { track?.isPlaying == true }

    var body: some View {
 switch family {
        case .accessoryInline:
            Label(track.map { "\($0.title) · \($0.artist)" } ?? "Melo", systemImage: "music.note")
        case .accessoryCircular:
     Button(intent: TogglePlayPauseIntent()) {
         ZStack {
      AccessoryWidgetBackground()
      Image(systemName: isPlaying ? "pause.fill" : "play.fill").font(.title2).widgetAccentable()
         }
     }
     .buttonStyle(.plain)
     .accessibilityLabel(Text(isPlaying ? "Pause" : "Lecture"))
        default:
     VStack(alignment: .leading, spacing: 2) {
         if let track {
      Label(track.title, systemImage: isPlaying ? "waveform" : "music.note")
   .font(.headline).widgetAccentable()
      Text(track.artist).font(.subheadline).foregroundStyle(.secondary)
      PlaybackProgress(isPlaying: isPlaying, startedAt: track.startedAt,
         elapsed: track.elapsed ?? 0, duration: track.duration, tint: .white)
  } else {
      Text("Melo").font(.headline)
      Text("Rien écouté pour l'instant").font(.subheadline).foregroundStyle(.secondary)
  }
     }
     .lineLimit(1)
     .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview("Petit", as: .systemSmall) { NowPlayingWidget() } timeline: { NowPlayingEntry.sample }
#Preview("Moyen", as: .systemMedium) { NowPlayingWidget() } timeline: { NowPlayingEntry.sample }
#Preview("Grand", as: .systemLarge) { NowPlayingWidget() } timeline: { NowPlayingEntry.sample }
#Preview("Verrouillé", as: .accessoryRectangular) { NowPlayingWidget() } timeline: { NowPlayingEntry.sample }
