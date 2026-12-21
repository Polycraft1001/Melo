import SwiftUI

/// Home tab, Spotify style: greeting, 2-column shortcut grid, horizontal shelves, browse tiles.
struct HomeView: View {
    @Environment(HomeViewModel.self) private var home
    @Environment(PlayerViewModel.self) private var player
    @Environment(SearchViewModel.self) private var search
    @Binding var selectedTab: RootView.Tab

    var body: some View {
        NavigationStack {
     ScrollView {
  VStack(alignment: .leading, spacing: 32) {
      header
      if home.isEmpty {
   welcome
      } else {
   if !home.shortcuts.isEmpty { shortcutsGrid }
   if !home.recentTracks.isEmpty {
trackShelf(title: "Écoutés récemment", tracks: home.recentTracks)
   }
   if !home.topTracks.isEmpty {
       trackShelf(title: "Tes incontournables", tracks: home.topTracks)
          }
   if !home.playlists.isEmpty { playlistsShelf }
      }
      browseGrid
  }
  .padding(.bottom, 24)
     }
     .background(Palette.background)
     .toolbar(.hidden, for: .navigationBar)
     .navigationDestination(for: StoredPlaylist.self) { LocalPlaylistView(playlist: $0) }
        }
    }

    // MARK: - Sections

    private var header: some View {
               VStack(alignment: .leading, spacing: 4) {
     Text("MELO").font(.mono(.caption, weight: .bold)).tracking(3).foregroundStyle(Palette.accent)
     Text(home.greeting)
  .meloHeading(.title2)
  .accessibilityAddTraits(.isHeader)
        }
            .padding(.horizontal, 16)
     .padding(.top, 12)
    }

    private var welcome: some View {
 VStack(alignment: .leading, spacing: 8) {
     Text("Bienvenue sur Melo")
         .font(.headline)
            Text("Cherche un titre, un artiste ou un album pour commencer. Tes écoutes, favoris et playlists apparaîtront ici.")
  .font(.subheadline)
         .foregroundStyle(Palette.textSecondary)
     Button { selectedTab = .search } label: {
         Label("Rechercher", systemImage: "magnifyingglass")
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(.black)
      .padding(.horizontal, 18)
      .frame(height: 40)
      .background(Capsule().fill(.tint))
            }
     .buttonStyle(PressableButtonStyle())
     .padding(.top, 6)
 }
        .padding(.horizontal, 16)
    }

    /// Spotify's 2×4 grid of quick-access tiles.
    private var shortcutsGrid: some View {
        let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return LazyVGrid(columns: columns, spacing: 8) {
     ForEach(home.shortcuts) { shortcut in
         shortcutTile(shortcut)
     }
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder private func shortcutTile(_ shortcut: HomeViewModel.Shortcut) -> some View {
        switch shortcut {
        case .favorites:
            NavigationLink { FavoritesView() } label: {
         ShortcutTile(title: String(localized: "Titres likés")) { LikedArtwork(size: 56) }
     }
     .buttonStyle(PressableButtonStyle(scale: 0.97))
        case .playlist(let playlist):
            NavigationLink(value: playlist) {
  ShortcutTile(title: playlist.name) {
      PlaylistMosaicView(urls: playlist.artworkURLs, size: 56)
  }
     }
     .buttonStyle(PressableButtonStyle(scale: 0.97))
        case .track(let track):
     Button {
         let tracks = home.recentTracks
  player.play(tracks, startAt: tracks.firstIndex(of: track) ?? 0)
     } label: {
  ShortcutTile(title: track.title, isCurrent: player.track?.id == track.id) {
      ArtworkView(url: track.artworkURL, size: 56, cornerStyle: .square)
  }
     }
     .buttonStyle(PressableButtonStyle(scale: 0.97))
     .trackActions(track)
        }
    }

    private func trackShelf(title: LocalizedStringKey, tracks: [Track]) -> some View {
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
  .padding(.horizontal, 16)
     }
            .scrollClipDisabled()
        }
    }

    private var playlistsShelf: some View {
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
  .padding(.horizontal, 16)
     }
            .scrollClipDisabled()
        }
    }

    private var browseGrid: some View {
 VStack(alignment: .leading, spacing: 12) {
     SectionHeader(title: "Parcourir")
     BrowseGrid(categories: home.browseCategories) { category in
  selectedTab = .search
         search.search(category.query)
     }
            .padding(.horizontal, 16)
        }
    }
}

/// Compact horizontal tile: artwork flush left, bold title, elevated background.
private struct ShortcutTile<Artwork: View>: View {
    let title: String
    var isCurrent = false
    @ViewBuilder let artwork: () -> Artwork

    var body: some View {
 HStack(spacing: 10) {
     artwork()
     Text(title)
         .font(.footnote.weight(.bold))
         .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
         .lineLimit(2)
  .multilineTextAlignment(.leading)
     Spacer(minLength: 0)
        }
 .frame(height: 56)
 .meloPanel(highlighted: isCurrent)
        .clipped()
 .accessibilityElement(children: .combine)
    }
}

/// Two-column grid of colored genre tiles with a tilted symbol, Spotify "Browse all" style.
struct BrowseGrid: View {
    let categories: [BrowseCategory]
    let select: (BrowseCategory) -> Void

    var body: some View {
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
 LazyVGrid(columns: columns, spacing: 10) {
     ForEach(categories) { category in
  Button { select(category) } label: {
      let color = Palette.categoryColors[(categories.firstIndex(of: category) ?? 0) % Palette.categoryColors.count]
      ZStack(alignment: .topLeading) {
   LinearGradient(colors: [color.opacity(0.18), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
          Image(systemName: category.symbol)
       .font(.system(size: 40, weight: .bold))
       .foregroundStyle(color.opacity(0.35))
       .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
       .padding(10)
       .accessibilityHidden(true)
   VStack(alignment: .leading, spacing: 2) {
       Text(category.title)
    .font(.mono(.subheadline, weight: .bold))
    .textCase(.uppercase)
    .foregroundStyle(color)
Rectangle().fill(color).frame(width: 18, height: 2)
   }
          .padding(12)
      }
      .frame(height: 88)
      .meloPanel(fill: Palette.surface)
      .overlay(alignment: .leading) { Rectangle().fill(color).frame(width: 2) }
         }
         .buttonStyle(PressableButtonStyle(scale: 0.96))
         .accessibilityLabel(Text(category.title))
     }
        }
    }
}

#Preview("Avec données") {
    let environment = AppEnvironment.preview()
    HomeView(selectedTab: .constant(.home))
 .meloEnvironment(environment)
}

#Preview("Vide") {
    let environment = AppEnvironment.preview(withSampleData: false)
    HomeView(selectedTab: .constant(.home))
        .meloEnvironment(environment)
}
