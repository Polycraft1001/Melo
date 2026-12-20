import SwiftUI

/// Remote album or playlist page.
struct CollectionDetailView: View {
    @State private var viewModel: CollectionDetailViewModel
    @Environment(PlayerViewModel.self) private var player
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
        artworkURL: viewModel.artworkURL, mosaic: nil,
        tracks: viewModel.tracks)
  .listRowSeparator(.hidden)
  .listRowInsets(EdgeInsets())

     switch viewModel.state {
     case .loading:
  ProgressView().frame(maxWidth: .infinity).padding().listRowSeparator(.hidden)
     case .failed(let message):
  StateView(kind: .error(message, retry: { Task { await viewModel.load() } }))
      .listRowSeparator(.hidden)
     case .loaded:
  ForEach(Array(viewModel.tracks.enumerated()), id: \.offset) { index, track in
      Button { player.play(viewModel.tracks, startAt: index) } label: {
   TrackRow(track: track, showsArtwork: !isAlbum, index: isAlbum ? index + 1 : nil)
      }
      .buttonStyle(.plain)
      .trackActions(track)
  }
     }
 }
 .listStyle(.plain)
 .navigationBarTitleDisplayMode(.inline)
 .toolbar {
     ToolbarItem(placement: .primaryAction) {
  Menu {
      Button { player.addToQueue(viewModel.tracks) } label: {
   Label("Ajouter à la file", systemImage: "text.badge.plus")
      }
      Button { isSaving = true } label: {
   Label("Enregistrer dans une playlist", systemImage: "music.note.list")
      }
  } label: {
      Image(systemName: "ellipsis.circle")
  }
  .disabled(viewModel.tracks.isEmpty)
  .accessibilityLabel(Text("Plus d'options"))
     }
 }
 .sheet(isPresented: $isSaving) { AddToPlaylistSheet(tracks: viewModel.tracks).meloEnvironment(environment) }
 .task { await viewModel.load() }
    }

    @Environment(AppEnvironment.self) private var environment
}

/// Header shared by remote collections and local playlists.
struct CollectionHeader: View {
    let title: String
    let subtitle: String
    let detail: String
    let artworkURL: URL?
    let mosaic: [URL]?
    let tracks: [Track]

    @Environment(PlayerViewModel.self) private var player

    var body: some View {
 VStack(spacing: 14) {
     Group {
  if let mosaic {
      PlaylistMosaicView(urls: mosaic, size: 220)
  } else {
      ArtworkView(url: artworkURL, size: 220)
  }
     }
     .shadow(color: .black.opacity(0.2), radius: 16, y: 8)

     VStack(spacing: 4) {
  Text(title).font(.title2.bold()).multilineTextAlignment(.center)
  if !subtitle.isEmpty {
      Text(subtitle).font(.headline).foregroundStyle(.tint)
  }
  if !detail.isEmpty {
      Text(detail).font(.caption).foregroundStyle(.secondary)
  }
     }
     .accessibilityElement(children: .combine)

     HStack(spacing: 12) {
  Button { player.play(tracks) } label: {
      Label("Lecture", systemImage: "play.fill").frame(maxWidth: .infinity)
  }
  Button { player.shufflePlay(tracks) } label: {
      Label("Aléatoire", systemImage: "shuffle").frame(maxWidth: .infinity)
  }
     }
     .buttonStyle(.bordered)
     .controlSize(.large)
     .font(.headline)
     .disabled(tracks.isEmpty)
 }
 .padding()
 .frame(maxWidth: .infinity)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    NavigationStack {
 CollectionDetailView(kind: .album(PreviewData.album), source: environment.source)
    }
    .environment(environment.appearance)
    .environment(environment.playerViewModel)
    .environment(environment.library)
}
