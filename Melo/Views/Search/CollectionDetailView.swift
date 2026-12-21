import SwiftUI

/// Remote album or playlist page.
struct CollectionDetailView: View {
    @State private var viewModel: CollectionDetailViewModel
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppEnvironment.self) private var environment
    @State private var isSaving = false

    init(kind: CollectionDetailViewModel.Kind, source: any MusicSourceService) {
 _viewModel = State(initialValue: CollectionDetailViewModel(kind: kind, source: source))
    }

    private var isAlbum: Bool {
        if case .album = viewModel.kind { true } else { false }
    }

    var body: some View {
 List {
     CollectionHeader(title: viewModel.title, subtitle: viewModel.subtitle,
        detail: [viewModel.detail, viewModel.totalDurationText].compactMap { $0 }.joined(separator: " · "),
        artworkURL: viewModel.artworkURL,
        tracks: viewModel.tracks,
        extraActions: AnyView(saveButton))
  .listRowInsets(EdgeInsets())
  .listRowBackground(Color.clear)
  .listRowSeparator(.hidden)

     switch viewModel.state {
     case .loading:
  ProgressView().frame(maxWidth: .infinity).padding().meloRow()
     case .failed(let message):
  StateView(kind: .error(message, retry: { Task { await viewModel.load() } })).meloRow()
     case .loaded:
  ForEach(Array(viewModel.tracks.enumerated()), id: \.offset) { index, track in
      Button { player.play(viewModel.tracks, startAt: index) } label: {
   TrackRow(track: track, showsArtwork: !isAlbum, index: isAlbum ? index + 1 : nil)
      }
      .buttonStyle(.plain)
      .trackActions(track)
      .meloRow()
  }
     }
 }
 .meloListStyle()
 .background { ArtworkGradientBackground(url: viewModel.artworkURL) }
 .navigationTitle(viewModel.title)
 .navigationBarTitleDisplayMode(.inline)
 .toolbarBackground(.hidden, for: .navigationBar)
 .sheet(isPresented: $isSaving) { AddToPlaylistSheet(tracks: viewModel.tracks).meloEnvironment(environment) }
 .task {
     await viewModel.load()
     player.prefetch(viewModel.tracks)
 }
    }

    private var saveButton: some View {
 HStack(spacing: 20) {
     Button { isSaving = true } label: {
  Image(systemName: "plus.circle")
      .font(.title2)
      .frame(width: 44, height: 44)
     }
     .accessibilityLabel(Text("Enregistrer dans une playlist"))
     Button { player.addToQueue(viewModel.tracks) } label: {
  Image(systemName: "text.badge.plus")
      .font(.title2)
      .frame(width: 44, height: 44)
     }
     .accessibilityLabel(Text("Ajouter à la file"))
 }
 .foregroundStyle(Palette.textSecondary)
 .disabled(viewModel.tracks.isEmpty)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    NavigationStack {
        CollectionDetailView(kind: .album(PreviewData.album), source: environment.source)
    }
    .meloEnvironment(environment)
}
