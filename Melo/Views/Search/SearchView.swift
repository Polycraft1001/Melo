import SwiftUI

/// Search tab, Spotify style: browse grid + recents when idle, live suggestions, chip filters, paginated results.
struct SearchView: View {
    @Environment(SearchViewModel.self) private var search
    @Environment(PlayerViewModel.self) private var player
    @Environment(HomeViewModel.self) private var home
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        @Bindable var search = search
        NavigationStack {
     content
  .background(Palette.background)
  .navigationTitle("Rechercher")
  .searchable(text: $search.query, placement: .navigationBarDrawer(displayMode: .always),
       prompt: Text("Que veux-tu écouter ?"))
  .onSubmit(of: .search) { search.submit() }
  .navigationDestination(for: CollectionDetailViewModel.Kind.self) { kind in
      CollectionDetailView(kind: kind, source: environment.source)
  }
        }
    }

    @ViewBuilder private var content: some View {
        if search.showsSuggestions {
     suggestionList
 } else if search.submittedQuery.isEmpty {
     idle
 } else {
     VStack(spacing: 0) {
  CategoryPicker(selection: Bindable(search).category)
  results
     }
 }
    }

    // MARK: - Suggestions & idle

    private var suggestionList: some View {
        List {
     suggestionRow(search.query) { search.submit() }
     ForEach(search.suggestions, id: \.self) { suggestion in
  suggestionRow(suggestion) { search.search(suggestion) }
     }
        }
        .meloListStyle()
        .scrollDismissesKeyboard(.immediately)
    }

    private func suggestionRow(_ text: String, action: @escaping () -> Void) -> some View {
 Button(action: action) {
     HStack(spacing: 14) {
  Image(systemName: "magnifyingglass")
      .foregroundStyle(Palette.textSecondary)
      .frame(width: 24)
  Text(text).lineLimit(1)
  Spacer(minLength: 0)
     }
     .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
 .meloRow(top: 10, bottom: 10, trailing: 16)
    }

    /// Recent searches, then "Browse all" genre tiles.
    private var idle: some View {
        ScrollView {
     VStack(alignment: .leading, spacing: 28) {
  if !search.recentSearches.isEmpty {
      VStack(alignment: .leading, spacing: 4) {
   HStack(alignment: .firstTextBaseline) {
       Text("Recherches récentes").font(.title3.bold())
       Spacer()
       Button("Effacer") { search.clearRecents() }
    .font(.footnote.weight(.semibold))
    .foregroundStyle(Palette.textSecondary)
   }
   .padding(.horizontal, 16)
   ForEach(search.recentSearches.prefix(6), id: \.self) { recent in
       HStack(spacing: 14) {
    Button { search.search(recent) } label: {
        HStack(spacing: 14) {
     Image(systemName: "clock.arrow.circlepath")
  .foregroundStyle(Palette.textSecondary)
         .frame(width: 24)
     Text(recent).lineLimit(1)
     Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    Button { search.removeRecent(recent) } label: {
        Image(systemName: "xmark")
     .font(.footnote.weight(.semibold))
     .foregroundStyle(Palette.textSecondary)
     .frame(width: 44, height: 44)
    }
    .accessibilityLabel(Text("Supprimer \(recent)"))
       }
       .padding(.leading, 16)
       .padding(.trailing, 4)
   }
      }
  }

  VStack(alignment: .leading, spacing: 12) {
      Text("Parcourir tout").font(.title3.bold()).padding(.horizontal, 16)
      BrowseGrid(categories: home.browseCategories) { category in
   search.search(category.query)
      }
      .padding(.horizontal, 16)
  }
     }
     .padding(.vertical, 12)
        }
 .scrollDismissesKeyboard(.immediately)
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
   .meloRow()
   .onAppear { search.loadMoreIfNeeded(currentItem: item) }
  }
  paginationFooter
     }
     .meloListStyle()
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
  TrackRow(track: track, subtitleOverride: [String(localized: "Titre"), track.artistName].joined(separator: " · "))
     }
     .buttonStyle(.plain)
     .trackActions(track)
        case .artist(let artist):
     // Artist pages come later: searching their songs is the most useful action for now.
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
     artworkURL: album.artworkURL, corner: .square, symbol: "square.stack")
     }
        case .playlist(let playlist):
     NavigationLink(value: CollectionDetailViewModel.Kind.playlist(playlist)) {
  ResultRow(title: playlist.title,
     subtitle: [String(localized: "Playlist"), playlist.author].compactMap { $0 }.joined(separator: " · "),
     artworkURL: playlist.artworkURL, corner: .square, symbol: "music.note.list")
     }
 }
    }

    @ViewBuilder private var paginationFooter: some View {
        if search.isLoadingMore {
     ProgressView().frame(maxWidth: .infinity).meloRow()
        } else if search.loadMoreFailed {
     Button("Charger plus de résultats") { search.loadMore() }
  .frame(maxWidth: .infinity)
  .meloRow()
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
     VStack(alignment: .leading, spacing: 3) {
  Text(title).font(.body.weight(.medium)).lineLimit(1)
  Text(subtitle).font(.subheadline).foregroundStyle(Palette.textSecondary).lineLimit(1)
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
      Chip(category.title, isSelected: selection == category) { selection = category }
  }
     }
     .padding(.horizontal, 16)
     .padding(.vertical, 8)
        }
 .animation(.snappy, value: selection)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    SearchView()
        .meloEnvironment(environment)
}
