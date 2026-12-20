import SwiftUI

/// Home tab: greeting, recent plays, favorites, playlists. Shortcuts when empty.
struct HomeView: View {
    @Environment(HomeViewModel.self) private var home
    @Environment(PlayerViewModel.self) private var player
    @Environment(SearchViewModel.self) private var search
    @Binding var selectedTab: RootView.Tab

    var body: some View {
 NavigationStack {
     ScrollView {
  VStack(alignment: .leading, spacing: 28) {
      if home.isEmpty {
   emptyState
      } else {
   if !home.recentTracks.isEmpty {
quickPicks
   }
   if !home.topTracks.isEmpty {
carousel(title: "Tes incontournables", tracks: home.topTracks)
   }
   if !home.favorites.isEmpty {
carousel(title: "Favoris", tracks: home.favorites)
   }
   if !home.playlists.isEmpty {
playlistsCarousel
   }
      }
      genreChips
  }
  .padding(.vertical)
     }
     .navigationTitle(Text(home.greeting))
     .navigationDestination(for: StoredPlaylist.self) { LocalPlaylistView(playlist: $0) }
 }
    }

    // MARK: - Sections

    /// Two-column grid of recent tracks, like a "resume listening" shelf.
    private var quickPicks: some View {
 VStack(alignment: .leading, spacing: 12) {
     SectionHeader(title: "Écoutés récemment")
     let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
     LazyVGrid(columns: columns, spacing: 10) {
  ForEach(home.recentTracks.prefix(6)) { track in
      Button { player.play(home.recentTracks, startAt: home.recentTracks.firstIndex(of: track) ?? 0) } label: {
   HStack(spacing: 10) {
ArtworkView(url: track.artworkURL, size: 52, cornerStyle: .square)
Text(track.title)
    .font(.footnote.weight(.semibold))
    .lineLimit(2)
    .multilineTextAlignment(.leading)
Spacer(minLength: 0)
   }
   .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.quaternary.opacity(0.6)))
   .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
   .accessibilityElement(children: .combine)
      }
      .buttonStyle(PressableButtonStyle(scale: 0.97))
      .foregroundStyle(.primary)
      .trackActions(track)
  }
     }
     .padding(.horizontal)
 }
    }

    private func carousel(title: LocalizedStringKey, tracks: [Track]) -> some View {
 VStack(alignment: .leading, spacing: 12) {
     SectionHeader(title: title)
     ScrollView(.horizontal, showsIndicators: false) {
  LazyHStack(alignment: .top, spacing: 14) {
      ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
   Button { player.play(tracks, startAt: index) } label: {
ArtworkCard(title: track.title, subtitle: track.artistName, artworkURL: track.artworkURL)
   }
   .buttonStyle(PressableButtonStyle())
   .trackActions(track)
      }
  }
  .padding(.horizontal)
     }
     .scrollClipDisabled()
 }
    }

    private var playlistsCarousel: some View {
 VStack(alignment: .leading, spacing: 12) {
     SectionHeader(title: "Tes playlists", action: ("Tout voir", { selectedTab = .library }))
     ScrollView(.horizontal, showsIndicators: false) {
  LazyHStack(alignment: .top, spacing: 14) {
      ForEach(home.playlists) { playlist in
   NavigationLink(value: playlist) {
ArtworkCard(title: playlist.name,
     subtitle: String(localized: "\(playlist.trackCount) titres"),
     artworkURL: nil, mosaic: playlist.artworkURLs)
   }
   .buttonStyle(PressableButtonStyle())
      }
  }
  .padding(.horizontal)
     }
     .scrollClipDisabled()
 }
    }

    private var emptyState: some View {
 VStack(alignment: .leading, spacing: 8) {
     Image(systemName: "waveform")
  .font(.system(size: 40, weight: .semibold))
  .foregroundStyle(.tint)
  .accessibilityHidden(true)
     Text("Bienvenue sur Melo")
  .font(.title.bold())
     Text("Cherche un titre pour commencer. Tes écoutes, favoris et playlists apparaîtront ici.")
  .foregroundStyle(.secondary)
     Button {
  selectedTab = .search
     } label: {
  Label("Rechercher", systemImage: "magnifyingglass")
      .font(.headline)
      .frame(maxWidth: .infinity)
     }
     .buttonStyle(.borderedProminent)
     .controlSize(.large)
     .padding(.top, 8)
 }
 .padding(.horizontal)
    }

    private var genreChips: some View {
 VStack(alignment: .leading, spacing: 12) {
     SectionHeader(title: "Explorer")
     let columns = [GridItem(.adaptive(minimum: 150), spacing: 10)]
     LazyVGrid(columns: columns, spacing: 10) {
  ForEach(Array(HomeViewModel.suggestedSearches.enumerated()), id: \.offset) { index, query in
      Button {
   selectedTab = .search
   search.category = .songs
   search.search(query)
      } label: {
   Text(query)
.font(.headline)
.foregroundStyle(.white)
.frame(maxWidth: .infinity, minHeight: 64, alignment: .bottomLeading)
.padding(12)
.background(
    LinearGradient(colors: [Self.chipColors[index % Self.chipColors.count],
       Self.chipColors[index % Self.chipColors.count].opacity(0.7)],
     startPoint: .topLeading, endPoint: .bottomTrailing),
    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
      }
      .buttonStyle(PressableButtonStyle(scale: 0.96))
  }
     }
     .padding(.horizontal)
 }
    }

    private static let chipColors: [Color] = [.pink, .orange, .indigo, .teal, .purple, .blue, .red, .green]
}

#Preview("Avec données") {
    let environment = AppEnvironment.preview()
    HomeView(selectedTab: .constant(.home))
 .environment(environment.appearance)
        .environment(environment.playerViewModel)
 .environment(environment.homeViewModel)
 .environment(environment.searchViewModel)
 .environment(environment.library)
}

#Preview("Vide") {
    let environment = AppEnvironment.preview(withSampleData: false)
    HomeView(selectedTab: .constant(.home))
        .environment(environment.appearance)
 .environment(environment.playerViewModel)
 .environment(environment.homeViewModel)
 .environment(environment.searchViewModel)
 .environment(environment.library)
}
