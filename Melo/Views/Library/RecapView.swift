import SwiftUI

/// "Récap" : top titres, top artistes, temps d'écoute, heures d'écoute, série de jours.
struct RecapView: View {
    private struct SharedImage: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    @Environment(LibraryRepository.self) private var library
    @Environment(PlayerViewModel.self) private var player
    @Environment(\.colorScheme) private var colorScheme
    @State private var period: ListeningRecap.Period = .month
    @State private var sharedImage: SharedImage?

    var body: some View {
        let now = Date.now
        let previousRange = period.previousRange(now: now)
        let plays = library.plays(since: previousRange?.lowerBound ?? period.start(now: now))
        let recap = ListeningRecap.make(plays, period: period, now: now)
        let comparison = previousRange.flatMap { range in
            RecapComparison(current: recap,
                            previous: ListeningRecap.make(plays.filter { range.contains($0.playedAt) }, period: .all))
        }
        List {
            Picker("Période", selection: $period) {
                ForEach(ListeningRecap.Period.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .listRowSeparator(.hidden)

            if recap.playCount == 0 {
                Text("Aucune écoute sur cette période.")
                    .foregroundStyle(Palette.textSecondary)
                    .listRowSeparator(.hidden)
            } else {
                stats(recap).listRowSeparator(.hidden)
                if let comparison { comparisonRow(comparison).listRowSeparator(.hidden) }

                SectionHeader(title: "Top titres")
                ForEach(Array(recap.topTracks.enumerated()), id: \.offset) { index, ranked in
                    Button { player.play(recap.topTracks.map(\.item), startAt: index) } label: {
                        HStack(spacing: 12) {
                            Text("\(index + 1)").font(.melo(.headline, weight: .bold)).foregroundStyle(Palette.accent).frame(width: 24)
                            TrackRow(track: ranked.item)
                            Text("×\(ranked.count)").font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .trackActions(ranked.item)
                }

                SectionHeader(title: "Top artistes")
                ForEach(Array(recap.topArtists.enumerated()), id: \.offset) { index, ranked in
                    HStack(spacing: 12) {
                        Text("\(index + 1)").font(.melo(.headline, weight: .bold)).foregroundStyle(Palette.accent).frame(width: 24)
                        Text(ranked.item).font(.body.weight(.semibold)).lineLimit(1)
                        Spacer()
                        Text("\(ranked.count) écoutes").font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
                    }
                }

                SectionHeader(title: "Heures d'écoute")
                HourChart(hours: recap.hours).frame(height: 90).listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .navigationTitle("Récap")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    sharedImage = RecapShareCard.image(recap: recap, period: period, colorScheme: colorScheme)
                        .map { SharedImage(image: $0) }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .disabled(recap.playCount == 0)
                .accessibilityLabel(Text("Partager le récap en image"))
            }
        }
        .sheet(item: $sharedImage) { ShareSheet(items: [$0.image]).ignoresSafeArea() }
    }

    private func comparisonRow(_ comparison: RecapComparison) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Par rapport à la période précédente").font(.caption).foregroundStyle(Palette.textSecondary)
            HStack(spacing: 16) {
                Text("Écoutes : \(RecapComparison.text(comparison.plays))")
                if let time = comparison.listeningTime {
                    Text("Temps : \(RecapComparison.text(time))")
                }
            }
            .font(.melo(.subheadline, weight: .bold))
        }
        .accessibilityElement(children: .combine)
    }

    private func stats(_ recap: ListeningRecap) -> some View {
        let hours = Int(recap.listeningTime / 3600), minutes = Int(recap.listeningTime / 60) % 60
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            stat("\(recap.playCount)", "écoutes")
            stat(hours > 0 ? "\(hours) h \(minutes)" : "\(minutes) min", "d'écoute (estimé)")
            stat("\(recap.distinctTracks)", "titres différents")
            stat("\(recap.distinctArtists)", "artistes")
            stat(String(localized: "\(recap.longestStreak) j"), "plus longue série")
            stat(recap.busiestHour.map { "\($0) h" } ?? "—", "heure préférée")
        }
    }

    private func stat(_ value: String, _ label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.melo(.title2, weight: .bold)).foregroundStyle(Palette.accent)
            Text(label).font(.caption).foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .meloPanel(fill: Palette.field)
    }
}

private struct HourChart: View {
    let hours: [Int]

    var body: some View {
        let peak = max(hours.max() ?? 1, 1)
        VStack(spacing: 4) {
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<24, id: \.self) { hour in
                    Capsule()
                        .fill(hours[hour] == peak ? Palette.accent : Palette.accent.opacity(0.35))
                        .frame(height: max(2, 70 * CGFloat(hours[hour]) / CGFloat(peak)))
                }
            }
            HStack {
                Text("0 h"); Spacer(); Text("12 h"); Spacer(); Text("23 h")
            }
            .font(.melo(.caption2)).foregroundStyle(Palette.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Répartition des écoutes par heure"))
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    NavigationStack { RecapView() }.meloEnvironment(environment)
}
