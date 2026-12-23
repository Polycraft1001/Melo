import SwiftUI
import UIKit

/// Picture of the recap, in the colors, font and shapes of the current theme.
/// Rendered outside the view tree: it must not read any object from the environment.
struct RecapShareCard: View {
    let recap: ListeningRecap
    let period: ListeningRecap.Period

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Mon récap Melo").font(.melo(.title, weight: .bold)).foregroundStyle(Palette.accent)
                Text(period.label).font(.melo(.subheadline)).foregroundStyle(Palette.textSecondary)
            }
            HStack(spacing: 10) {
                figure("\(recap.playCount)", "écoutes")
                figure("\(Int(recap.listeningTime / 60)) min", "d'écoute (estimé)")
            }
            ranking("Top titres", recap.topTracks.map { "\($0.item.title) · \($0.item.artistName)" })
            ranking("Top artistes", recap.topArtists.map(\.item))
        }
        .padding(24)
        .frame(width: 360, alignment: .leading)
        .background(Palette.background)
    }

    private func figure(_ value: String, _ label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.melo(.title2, weight: .bold)).foregroundStyle(Palette.accent)
            Text(label).font(.caption).foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Palette.field, in: Theme.skin.tileShape)
    }

    private func ranking(_ title: LocalizedStringKey, _ rows: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.melo(.headline, weight: .bold)).foregroundStyle(.primary)
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: 10) {
                    Text("\(index + 1)").font(.melo(.subheadline, weight: .bold)).foregroundStyle(Palette.accent)
                        .frame(width: 18)
                    Text(row).font(.subheadline).foregroundStyle(.primary).lineLimit(1)
                }
            }
        }
    }

    @MainActor
    static func image(recap: ListeningRecap, period: ListeningRecap.Period, colorScheme: ColorScheme) -> UIImage? {
        let renderer = ImageRenderer(content: RecapShareCard(recap: recap, period: period)
            .environment(\.colorScheme, colorScheme))
        renderer.scale = 3
        return renderer.uiImage
    }
}
