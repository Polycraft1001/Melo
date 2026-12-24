import SwiftUI

/// Home tab, built from the user's own listening: "Reprendre" card, shortcuts, last titles laid out
/// like the theme, recommendations, favourite artists (tap = instant mix), discoveries, shelves.
struct HomeView: View {
    @Environment(HomeViewModel.self) private var home
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppEnvironment.self) private var environment
    @Binding var selectedTab: RootView.Tab
    @State private var isImporting = false
    @State private var loadingArtist: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    header
                    if home.isEmpty {
                        welcome
                    } else {
                        if let track = home.lastTrack { resumeCard(track) }
                        if !home.shortcuts.isEmpty { shortcutsGrid }
                        if !home.recentTracks.isEmpty { ThemedRecentShelf(tracks: home.recentTracks) }
                        RecommendationShelves()
                        if !home.topArtists.isEmpty { artistsShelf }
                        ForEach(home.discoveries) { discovery in
                            trackShelf(title: "Parce que tu écoutes \(discovery.artist)", tracks: discovery.tracks)
                        }
                        if home.isLoadingDiscoveries && home.discoveries.isEmpty { discoveriesPlaceholder }
                        if !home.topTracks.isEmpty {
                            trackShelf(title: "Tes incontournables", tracks: home.topTracks)
                        }
                        if !home.playlists.isEmpty { playlistsShelf }
                    }
                }
                .padding(.bottom, 24)
            }
            .background { ThemeBackground() }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: StoredPlaylist.self) { LocalPlaylistView(playlist: $0) }
            .musicDestinations()
            .task(id: home.topArtists.prefix(2).map(\.name)) { await home.loadDiscoveries() }
            .task(id: home.recommendationTrigger) { await home.loadRecommendations() }
            .refreshable {
                // Own task: redrawing the page during the refresh must not cancel it.
                await Task {
                    async let discoveries: Void = home.loadDiscoveries(force: true)
                    async let recommendations: Void = home.loadRecommendations(force: true)
                    _ = await (discoveries, recommendations)
                }.value
            }
            .sheet(isPresented: $isImporting) {
                ImportPlaylistView().meloEnvironment(environment)
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(home.greeting)
                .meloHeading(.largeTitle)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    /// First launch: two clear ways to get started instead of an empty page.
    private var welcome: some View {
        VStack(alignment: .leading, spacing: 12) {
            ThemeEmblem(size: 96)
            Text("Bienvenue sur Melo")
                .meloHeading(.title2)
            Text("Cherche un titre ou importe une playlist Spotify, Deezer ou YouTube. Ton accueil se construira ensuite à partir de ce que tu écoutes.")
                .font(.subheadline)
                .foregroundStyle(Palette.textSecondary)
            HStack(spacing: 10) {
                Button { selectedTab = .search } label: {
                    Label("Rechercher", systemImage: "magnifyingglass")
                }
                .buttonStyle(MeloButtonStyle(primary: true))
                Button { isImporting = true } label: {
                    Label("Importer", systemImage: "square.and.arrow.down")
                }
                .buttonStyle(MeloButtonStyle(primary: false))
            }
            .padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .meloPanel()
        .padding(.horizontal, 16)
    }

    /// Big card to pick up where the user left off.
    private func resumeCard(_ track: Track) -> some View {
        let isCurrent = player.track?.id == track.id
        return HStack(spacing: 14) {
            ArtworkView(url: track.artworkURL, size: 76)
            VStack(alignment: .leading, spacing: 4) {
                Text(isCurrent ? "En cours" : "Reprendre")
                    .font(.melo(.footnote, weight: .bold))
                    .foregroundStyle(Palette.accent)
                Text(track.title)
                    .font(.headline)
                    .lineLimit(2)
                Text(track.artistName)
                    .font(.melo(.caption))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            BigPlayButton(isPlaying: isCurrent && player.isPlaying, size: 48) {
                if isCurrent {
                    player.togglePlayPause()
                } else {
                    let tracks = home.recentTracks
                    player.play(tracks, startAt: tracks.firstIndex(of: track) ?? 0)
                }
            }
        }
        .padding(12)
        .background(alignment: .trailing) { ThemeEmblem(size: 130).opacity(0.16).offset(x: 20) }
        .meloPanel()
        .padding(.horizontal, 16)
        .trackActions(track)
    }

    /// Spotify's 2×3 grid of quick-access tiles.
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

    /// Most listened artists. Tap: artist page. Long press: fresh mix of their songs.
    private var artistsShelf: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Tes artistes")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(home.topArtists) { artist in
                        NavigationLink(value: ArtistRoute(artistID: nil, name: artist.name)) {
                            ArtworkCard(title: artist.name, subtitle: String(localized: "Artiste"),
                                        artworkURL: artist.artworkURL, size: 104, circular: true)
                                .overlay(alignment: .top) {
                                    if loadingArtist == artist.name {
                                        LoadingDots()
                                            .foregroundStyle(Palette.accent)
                                            .frame(width: 104, height: 104)
                                            .background(Circle().fill(.black.opacity(0.55)))
                                    }
                                }
                        }
                        .buttonStyle(PressableButtonStyle())
                        .contextMenu {
                            Button { playMix(of: artist.name) } label: { Label("Lancer un mix", systemImage: "shuffle") }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollClipDisabled()
        }
    }

    private var discoveriesPlaceholder: some View {
        HStack(spacing: 8) {
            LoadingDots()
            Text("Recherche de nouveautés").font(.melo(.caption2))
        }
        .foregroundStyle(Palette.accent)
        .padding(.horizontal, 16)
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

    // MARK: - Actions

    private func playMix(of artist: String) {
        loadingArtist = artist
        Task {
            defer { loadingArtist = nil }
            guard let page = try? await environment.source.search(artist, category: .songs) else { return }
            let tracks = HomeViewModel.discoveryTracks(page.tracks, artist: artist, known: [])
            player.shufflePlay(tracks.isEmpty ? page.tracks : tracks)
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
                .font(.melo(.footnote, weight: .bold))
                .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .frame(height: 56)
        .meloPanel(highlighted: isCurrent, shape: Theme.skin.tileShape)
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
                        color.opacity(0.16)
                        Image(systemName: category.symbol)
                            .font(.system(size: 40, weight: .bold))
                            .foregroundStyle(color.opacity(0.35))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .padding(10)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(category.title)
                                .font(.melo(.headline, weight: .bold))
                                .foregroundStyle(color)
                        }
                        .padding(12)
                    }
                    .frame(height: 88)
                    .meloPanel(fill: Palette.surface)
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
