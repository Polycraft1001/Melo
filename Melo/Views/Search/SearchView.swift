import SwiftUI

/// Search tab: recents, live suggestions, filters, paginated results.
struct SearchView: View {
    @Environment(SearchViewModel.self) private var search
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
 @Bindable var search = search
 NavigationStack {
     content
  .navigationTitle("Rechercher")
  .searchable(text: $search.query, placement: .navigationBarDrawer(displayMode: .always),
       prompt: Text("Titres, artistes, albums…"))
  .onSubmit(of: .search) { search.submit() }
  .navigationDestination(for: CollectionDetailViewModel.Kind.self) { kind in
      CollectionDetailView(kind: kind, source: environment.source)
  }
 }
    }

    @Environment(AppEnvironment.self) private var environment

    @ViewBuilder private var content: some View {
 if search.showsSuggestions {
     suggestionList
 } else if search.submittedQuery.isEmpty {
     recents
 } else {
     VStack(spacing: 0) {
  CategoryPicker(selection: Bindable(search).category)
  results
     }
 }
    }

    // MARK: - Suggestions & recents

    private var suggestionList: some View {
 List {
     Button { search.submit() } label: {
  Label(search.query, systemImage: "magnifyingglass")
     }
     ForEach(search.suggestions, id: \.self) { suggestion in
  Button { search.search(suggestion) } label: {
      Label(suggestion, systemImage: "magnifyingglass")
  }
     }
 }
 .listStyle(.plain)
 .foregroundStyle(.primary)
    }

    @ViewBuilder private var recents: some View {
 if search.recentSearches.isEmpty {
     StateView(kind: .empty(symbol: "magnifyingglass",
title: "Trouve ta musique",
       message: "Cherche un titre, un artiste, un album ou une playlist."))
 } else {
     List {
  Section {
      ForEach(search.recentSearches, id: \.self) { recent in
   Button { search.search(recent) } label: {
Label(recent, systemImage: "clock.arrow.circlepath")
   }
   .foregroundStyle(.primary)
   .swipeActions {
Button("Supprimer", role: .destructive) { search.removeRecent(recent) }
   }
      }
  } header: {
      HStack {
   Text("Recherches récentes")
   Spacer()
   Button("Effacer") { search.clearRecents() }.font(.caption)
      }
  }
     }
     .listStyle(.plain)
 }
    }

    // MARK: - Results

    @ViewBuilder private var results: some View {
 switch search.state {
 case .idle, .loading:
     StateView(kind: .loading())
 case .empty:
     StateView(kind: .empty(symbol: "music.note.list", title: "Aucun résultat",
       message: "Essaie avec d'autres mots ou un autre filtre."))
 case .failed(let message):
     StateView(kind: .error(message, retry: { search.retry() }))
 case .loaded:
     List {
  ForEach(search.items) { item in
      row(for: item)
   .onAppear { search.loadMoreIfNeeded(currentItem: item) }
  }
  paginationFooter
     }
     .listStyle(.plain)
     .scrollDismissesKeyboard(.immediately)
        }
    }

    @ViewBuilder private func row(for item: SearchItem) -> some View {
 switch item {
 case .track(let track):
     Button {
  let tracks = search.result?.tracks ?? [track]
  player.play(tracks, startAt: tracks.firstIndex(of: track) ?? 0)
     } label: {
  TrackRow(track: track)
     }
     .buttonStyle(.plain)
     .trackActions(track)
        case .artist(let artist):
     // Artist pages come in V2: searching their songs is the most useful action for now.
     Button {
  search.category = .songs
  search.search(artist.name)
     } label: {
  ResultRow(title: artist.name, subtitle: artist.subtitle ?? String(localized: "Artiste"),
     artworkURL: artist.artworkURL, corner: .circle, symbol: "person.fill")
     }
     .buttonStyle(.plain)
        case .album(let album):
     NavigationLink(value: CollectionDetailViewModel.Kind.album(album)) {
  ResultRow(title: album.title,
     subtitle: [String(localized: "Album"), album.artistName, album.year].compactMap { $0 }
  .filter { !$0.isEmpty }.joined(separator: " · "),
     artworkURL: album.artworkURL, corner: nil, symbol: "square.stack")
     }
 case .playlist(let playlist):
     NavigationLink(value: CollectionDetailViewModel.Kind.playlist(playlist)) {
  ResultRow(title: playlist.title,
     subtitle: [String(localized: "Playlist"), playlist.author].compactMap { $0 }.joined(separator: " · "),
     artworkURL: playlist.artworkURL, corner: nil, symbol: "music.note.list")
     }
        }
    }

    @ViewBuilder private var paginationFooter: some View {
 if search.isLoadingMore {
     ProgressView().frame(maxWidth: .infinity).listRowSeparator(.hidden)
 } else if search.loadMoreFailed {
     Button("Charger plus de résultats") { search.loadMore() }
  .frame(maxWidth: .infinity)
  .listRowSeparator(.hidden)
 }
    }
}

/// Row for artists, albums and playlists.
private struct ResultRow: View {
    let title: String
    let subtitle: String
    let artworkURL: URL?
    let corner: ArtworkCornerStyle?
    let symbol: String

    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
 HStack(spacing: 12) {
     ArtworkView(url: artworkURL, size: appearance.listDensity.artworkSize,
   cornerStyle: corner, placeholderSymbol: symbol)
     VStack(alignment: .leading, spacing: 2) {
  Text(title).lineLimit(1)
  Text(subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
     }
     Spacer(minLength: 0)
 }
 .padding(.vertical, appearance.listDensity.rowPadding)
 .contentShape(Rectangle())
 .accessibilityElement(children: .combine)
    }
}

/// Horizontal filter chips.
private struct CategoryPicker: View {
    @Binding var selection: SearchCategory

    var body: some View {
 ScrollView(.horizontal, showsIndicators: false) {
     HStack(spacing: 8) {
  ForEach(SearchCategory.allCases) { category in
      let isSelected = selection == category
      Button { selection = category } label: {
   Text(category.title)
.font(.subheadline.weight(.medium))
.padding(.horizontal, 14)
.padding(.vertical, 8)
.background(Capsule().fill(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary)))
.foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
      }
      .buttonStyle(.plain)
      .accessibilityAddTraits(isSelected ? .isSelected : [])
  }
     }
     .padding(.horizontal)
     .padding(.vertical, 8)
 }
 .animation(.snappy, value: selection)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    SearchView()
        .environment(environment.appearance)
        .environment(environment.playerViewModel)
        .environment(environment.searchViewModel)
 .environment(environment.library)
 .environment(environment)
}
