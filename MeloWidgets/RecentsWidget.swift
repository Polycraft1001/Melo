import SwiftUI
import WidgetKit

/// Four recent covers; a tap plays the track.
struct RecentsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MeloRecents", provider: NowPlayingProvider()) { entry in
            RecentsWidgetView(recents: Array(entry.recents.prefix(4)))
        }
 .configurationDisplayName("Écoutés récemment")
        .description("Relance un de tes derniers titres d'un toucher.")
 .supportedFamilies([.systemMedium])
    }
}

private struct RecentsWidgetView: View {
    let recents: [WidgetRecent]

    private var skin: WidgetSkin { .current }

    var body: some View {
 content.containerBackground(for: .widget) { WidgetBackdrop(skin: skin) }
    }

    @ViewBuilder private var content: some View {
        if recents.isEmpty {
     EmptyPlayer(skin: skin)
 } else {
     VStack(alignment: .leading, spacing: 8) {
         Label("Écoutés récemment", systemImage: "clock.arrow.circlepath")
      .font(skin.font(12, .bold)).foregroundStyle(skin.accent).widgetAccentable()
         HStack(alignment: .top, spacing: 10) {
      ForEach(recents) { recent in
   Button(intent: PlayTrackIntent(trackID: recent.id)) { tile(recent) }
       .buttonStyle(.plain)
      }
         }
         .frame(maxWidth: .infinity, alignment: .leading)
     }
     .frame(maxHeight: .infinity)
 }
    }

    private func tile(_ recent: WidgetRecent) -> some View {
        VStack(alignment: .leading, spacing: 3) {
     WidgetCover(id: recent.id, side: 66, skin: skin)
     Text(recent.title).font(skin.font(11, .semibold)).foregroundStyle(.white)
            Text(recent.artist).font(skin.font(10)).foregroundStyle(skin.secondary)
        }
 .lineLimit(1)
        .frame(width: 66, alignment: .leading)
    }
}

#Preview("Récents", as: .systemMedium) { RecentsWidget() } timeline: { NowPlayingEntry.sample }
