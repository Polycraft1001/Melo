import SwiftUI

/// Lyrics of the current track (LRCLIB). Synced lyrics follow playback; tap a line to seek.
struct LyricsView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lyrics.textScale") private var textScale = 1.0
    @ScaledMetric(relativeTo: .title3) private var plainSize: CGFloat = 20
    @State private var state: LoadState = .loading
    @State private var loadedFor: String?
    @State private var isSharing = false

    enum LoadState: Equatable {
        case loading
        case loaded(Lyrics)
        case notFound
        case failed
    }

    private static let scaleRange = 0.7...1.6
    private static let scaleStep = 0.15
    private let service = LyricsService()

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { ThemeBackground() }
                .navigationTitle(player.track?.title ?? String(localized: "Paroles"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarLeading) {
                        sizeMenu
                        Button { isSharing = true } label: { Image(systemName: "square.and.arrow.up") }
                            .disabled(shareableLines.isEmpty)
                            .accessibilityLabel(Text("Partager un extrait"))
                    }
                    ToolbarItem(placement: .confirmationAction) { Button("OK") { dismiss() } }
                }
                .sheet(isPresented: $isSharing) {
                    if let track = player.track { LyricsShareSheet(track: track, lines: shareableLines) }
                }
        }
        // Reloads when the track changes while the sheet is open.
        .task(id: player.track?.id) { await load() }
    }

    private var shareableLines: [String] {
        guard case .loaded(let lyrics) = state else { return [] }
        let lines = lyrics.synced.isEmpty
            ? (lyrics.plain ?? "").components(separatedBy: .newlines)
            : lyrics.synced.map(\.text)
        return lines.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    private var sizeMenu: some View {
        Menu {
            Button { changeScale(by: Self.scaleStep) } label: {
                Label("Agrandir", systemImage: "textformat.size.larger")
            }
            .disabled(textScale >= Self.scaleRange.upperBound)
            Button { changeScale(by: -Self.scaleStep) } label: {
                Label("Réduire", systemImage: "textformat.size.smaller")
            }
            .disabled(textScale <= Self.scaleRange.lowerBound)
            Button("Taille normale") { textScale = 1 }
        } label: {
            Image(systemName: "textformat.size")
        }
        .menuActionDismissBehavior(.disabled) // several taps in a row
        .accessibilityLabel(Text("Taille du texte"))
    }

    private func changeScale(by step: Double) {
        textScale = min(max(textScale + step, Self.scaleRange.lowerBound), Self.scaleRange.upperBound)
    }

    @ViewBuilder private var content: some View {
        switch state {
        case .loading:
            ProgressView()
        case .notFound:
            message("Aucune parole trouvée pour ce titre.")
        case .failed:
            VStack(spacing: 12) {
                message("Impossible de charger les paroles. Vérifie ta connexion.")
                Button("Réessayer") { Task { await load(force: true) } }.buttonStyle(MeloButtonStyle(primary: false))
            }
        case .loaded(let lyrics) where lyrics.isInstrumental:
            message("Titre instrumental.")
        case .loaded(let lyrics) where !lyrics.synced.isEmpty:
            SyncedLyricsList(lines: lyrics.synced, textScale: textScale)
        case .loaded(let lyrics):
            ScrollView {
                Text(lyrics.plain ?? "")
                    .font(.system(size: plainSize * textScale, weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(24)
                Text("Paroles non synchronisées · LRCLIB")
                    .font(.melo(.caption2)).foregroundStyle(Palette.textSecondary).padding(.bottom, 24)
            }
        }
    }

    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text).foregroundStyle(Palette.textSecondary).multilineTextAlignment(.center).padding(24)
    }

    private func load(force: Bool = false) async {
        guard let track = player.track else { state = .notFound; return }
        guard force || loadedFor != track.id else { return }
        state = .loading
        // Saved with the download: no network needed.
        if let saved = await OfflineLyrics.shared.lyrics(for: track.id) {
            guard !Task.isCancelled else { return }
            state = .loaded(saved)
            loadedFor = track.id
            return
        }
        do {
            let lyrics = try await service.lyrics(for: track)
            guard !Task.isCancelled else { return }
            state = lyrics.map(LoadState.loaded) ?? .notFound
            loadedFor = track.id
        } catch {
            if !Task.isCancelled { state = .failed }
        }
    }
}

private struct SyncedLyricsList: View {
    let lines: [Lyrics.Line]
    let textScale: Double
    @Environment(PlayerViewModel.self) private var player
    @ScaledMetric(relativeTo: .title2) private var lineSize: CGFloat = 22

    var body: some View {
        // Small lead: the line lights up as it starts, not after.
        let current = Lyrics(synced: lines).currentIndex(at: player.displayedTime + 0.3)
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                        Button { player.seek(to: line.time) } label: {
                            Text(line.text.isEmpty ? "♪" : line.text)
                                .font(.system(size: lineSize * textScale, weight: .bold))
                                .foregroundStyle(index == current ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(Palette.textSecondary.opacity(0.6)))
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                        .id(index)
                    }
                    Text("Paroles synchronisées · LRCLIB")
                        .font(.melo(.caption2)).foregroundStyle(Palette.textSecondary)
                }
                .padding(24)
            }
            .onChange(of: current) { _, index in
                guard let index else { return }
                withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo(index, anchor: .center) }
            }
            .onAppear { if let current { proxy.scrollTo(current, anchor: .center) } }
        }
    }
}
