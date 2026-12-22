import SwiftUI

/// Lyrics of the current track (LRCLIB). Synced lyrics follow playback; tap a line to seek.
struct LyricsView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var state: LoadState = .loading
    @State private var loadedFor: String?

    enum LoadState: Equatable {
 case loading
 case loaded(Lyrics)
        case notFound
 case failed
    }

    private let service = LyricsService()

    var body: some View {
 NavigationStack {
     content
  .frame(maxWidth: .infinity, maxHeight: .infinity)
  .background { ThemeBackground() }
  .navigationTitle(player.track?.title ?? String(localized: "Paroles"))
  .navigationBarTitleDisplayMode(.inline)
  .toolbar {
      ToolbarItem(placement: .confirmationAction) { Button("OK") { dismiss() } }
  }
 }
        // Reloads when the track changes while the sheet is open.
        .task(id: player.track?.id) { await load() }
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
     SyncedLyricsList(lines: lyrics.synced)
        case .loaded(let lyrics):
     ScrollView {
  Text(lyrics.plain ?? "")
      .font(.title3.weight(.semibold))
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
    @Environment(PlayerViewModel.self) private var player

    var body: some View {
 // Small lead: the line lights up as it starts, not after.
 let current = Lyrics(synced: lines).currentIndex(at: player.displayedTime + 0.3)
        ScrollViewReader { proxy in
     ScrollView {
  LazyVStack(alignment: .leading, spacing: 18) {
      ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
   Button { player.seek(to: line.time) } label: {
Text(line.text.isEmpty ? "♪" : line.text)
    .font(.title2.weight(.bold))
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
