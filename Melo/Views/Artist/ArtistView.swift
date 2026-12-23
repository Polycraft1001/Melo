import SwiftUI

/// Artist page: photo, play/shuffle, follow, popular tracks, then albums, singles, videos…
struct ArtistView: View {
    @State private var viewModel: ArtistViewModel
    @State private var isAboutExpanded = false
    @Environment(PlayerViewModel.self) private var player
    private let followed = FollowedArtists.shared

    init(route: ArtistRoute, source: any MusicSourceService) {
        _viewModel = State(initialValue: ArtistViewModel(route: route, source: source))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                switch viewModel.state {
                case .loading:
                    ProgressView().frame(maxWidth: .infinity).padding(40)
                case .failed(let message):
                    StateView(kind: .error(message, retry: { Task { await viewModel.load() } }))
                case .loaded:
                    if let page = viewModel.page { content(page) }
                }
            }
            .padding(.bottom, 24)
        }
        .background { ThemeBackground() }
        .navigationTitle(viewModel.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            photo
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.name)
                    .meloHeading(.largeTitle)
                    .accessibilityAddTraits(.isHeader)
                if let listeners = viewModel.page?.artist.subtitle {
                    Text(listeners).font(.melo(.subheadline)).foregroundStyle(Palette.textSecondary)
                }
            }
            if let page = viewModel.page {
                if !page.topTracks.isEmpty {
                    HStack(spacing: 12) {
                        Button { player.play(page.topTracks) } label: { Label("Lecture", systemImage: "play.fill") }
                            .buttonStyle(MeloButtonStyle())
                        Button { player.shufflePlay(page.topTracks) } label: { Label("Aléatoire", systemImage: "shuffle") }
                            .buttonStyle(MeloButtonStyle(primary: false))
                    }
                }
                followButton(page)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func followButton(_ page: ArtistPage) -> some View {
        let isFollowing = followed.isFollowing(page.artist.id)
        return Button { followed.toggle(page) } label: {
            Label(isFollowing ? "Suivi" : "Suivre", systemImage: isFollowing ? "bell.fill" : "bell")
        }
        .buttonStyle(MeloButtonStyle(primary: false))
        .accessibilityHint(Text("Affiche ses nouvelles sorties sur l'accueil"))
        .accessibilityAddTraits(isFollowing ? .isSelected : [])
    }

    private var photo: some View {
        Color.clear
            .frame(height: 260)
            .frame(maxWidth: .infinity)
            .overlay {
                GeometryReader { proxy in
                    ArtworkView(url: viewModel.artworkURL, size: proxy.size.width,
                                cornerStyle: .square, placeholderSymbol: "person.fill")
                        .frame(width: proxy.size.width, height: proxy.size.height)
                }
            }
            .meloPanel(fill: Palette.elevated)
    }

    // MARK: - Content

    @ViewBuilder private func content(_ page: ArtistPage) -> some View {
        if !page.topTracks.isEmpty { popularTracks(page) }
        ForEach(page.sections) { section in shelf(section) }
        if let about = page.about { aboutPanel(about) }
    }

    private func popularTracks(_ page: ArtistPage) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                SectionHeader(title: "Titres populaires")
                if let id = page.allTracksPlaylistID {
                    seeAll(CollectionDetailViewModel.Kind.playlist(
                        Playlist(id: id, title: page.artist.name, artworkURL: page.artist.artworkURL)))
                }
            }
            ForEach(Array(page.topTracks.enumerated()), id: \.offset) { index, track in
                Button { player.play(page.topTracks, startAt: index) } label: { TrackRow(track: track) }
                    .buttonStyle(.plain)
                    .trackActions(track)
            }
            .padding(.horizontal, 16)
        }
    }

    private func shelf(_ section: ArtistPage.Section) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                SectionHeader(title: LocalizedStringKey(section.title))
                if let more = section.more { seeAll(ReleasesRoute(title: section.title, more: more)) }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(section.items) { SearchItemCard(item: $0) }
                }
                .padding(.horizontal, 16)
            }
            .scrollClipDisabled()
        }
    }

    private func seeAll(_ value: some Hashable) -> some View {
        NavigationLink(value: value) {
            Text("Tout voir").font(.melo(.subheadline, weight: .semibold)).foregroundStyle(Palette.accent)
        }
        .padding(.trailing, 16)
    }

    private func aboutPanel(_ about: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("À propos").meloHeading(.title3)
            Text(about)
                .font(.subheadline)
                .foregroundStyle(Palette.textSecondary)
                .lineLimit(isAboutExpanded ? nil : 5)
            Button(isAboutExpanded ? "Réduire" : "Lire la suite") {
                withAnimation { isAboutExpanded.toggle() }
            }
            .font(.melo(.subheadline, weight: .semibold))
            .foregroundStyle(Palette.accent)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .meloPanel()
        .padding(.horizontal, 16)
    }
}

/// Card of a shelf or grid: opens the album, playlist or artist, or plays the video.
struct SearchItemCard: View {
    let item: SearchItem
    @Environment(PlayerViewModel.self) private var player

    var body: some View {
        Group {
            switch item {
            case .track(let track):
                Button { player.play([track]) } label: {
                    ArtworkCard(title: track.title, subtitle: track.artistName, artworkURL: track.artworkURL)
                }
                .trackActions(track)
            case .album(let album):
                NavigationLink(value: CollectionDetailViewModel.Kind.album(album)) {
                    ArtworkCard(title: album.title, subtitle: album.year ?? album.artistName, artworkURL: album.artworkURL)
                }
            case .playlist(let playlist):
                NavigationLink(value: CollectionDetailViewModel.Kind.playlist(playlist)) {
                    ArtworkCard(title: playlist.title, subtitle: playlist.author ?? "", artworkURL: playlist.artworkURL)
                }
            case .artist(let artist):
                NavigationLink(value: ArtistRoute(artist)) {
                    ArtworkCard(title: artist.name, subtitle: artist.subtitle ?? "",
                                artworkURL: artist.artworkURL, size: 120, circular: true)
                }
            }
        }
        .buttonStyle(PressableButtonStyle())
    }
}

/// Grid of all the albums or singles of an artist.
struct ReleasesView: View {
    let route: ReleasesRoute
    let source: any MusicSourceService
    @State private var items: [SearchItem]?
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            if let items {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 16)], spacing: 20) {
                    ForEach(items) { SearchItemCard(item: $0) }
                }
                .padding(16)
            } else if let errorMessage {
                StateView(kind: .error(errorMessage, retry: { Task { await load() } }))
            } else {
                ProgressView().frame(maxWidth: .infinity).padding(40)
            }
        }
        .background { ThemeBackground() }
        .navigationTitle(route.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { if items == nil { await load() } }
    }

    private func load() async {
        errorMessage = nil
        do {
            items = try await source.releases(route.more)
        } catch {
            errorMessage = MusicSourceError.from(error).errorDescription ?? ""
        }
    }
}

/// Artist page opened from a menu or from the player.
struct ArtistSheet: View {
    let route: ArtistRoute
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ArtistView(route: route, source: environment.source)
                .musicDestinations()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Fermer") { dismiss() } }
                }
        }
        .tint(environment.appearance.resolvedAccent)
    }
}

private struct MusicDestinations: ViewModifier {
    @Environment(AppEnvironment.self) private var environment

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: CollectionDetailViewModel.Kind.self) {
                CollectionDetailView(kind: $0, source: environment.source)
            }
            .navigationDestination(for: ArtistRoute.self) { ArtistView(route: $0, source: environment.source) }
            .navigationDestination(for: ReleasesRoute.self) { ReleasesView(route: $0, source: environment.source) }
    }
}

extension View {
    /// Album, playlist and artist pages, for the root of a `NavigationStack`.
    func musicDestinations() -> some View { modifier(MusicDestinations()) }
}

#Preview {
    let environment = AppEnvironment.preview()
    ArtistSheet(route: ArtistRoute(PreviewData.artist)).meloEnvironment(environment)
}
