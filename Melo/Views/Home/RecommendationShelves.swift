import SwiftUI

/// Recommendations of the Home tab: new releases, "Pour toi", mixes and artists to discover.
struct RecommendationShelves: View {
    @Environment(HomeViewModel.self) private var home
    @Environment(PlayerViewModel.self) private var player
    private let blocklist = RecommendationBlocklist.shared
    private let followed = FollowedArtists.shared

    // Filtered here, so that "Ne plus recommander" acts at once.
    private var suggestions: [Recommender.Suggestion] { home.forYou.filter { blocklist.allows($0.track) } }
    private var artists: [Track] { home.newArtists.filter { blocklist.allows($0) } }
    private var allowedMixes: [HomeViewModel.Mix] {
        home.mixes.filter { blocklist.allows(artist: $0.artist) }.compactMap { mix in
            let tracks = mix.tracks.filter { blocklist.allows($0) }
            return tracks.isEmpty ? nil : HomeViewModel.Mix(artist: mix.artist, tracks: tracks)
        }
    }

    var body: some View {
        if !followed.releases.isEmpty { newReleases }
        if !suggestions.isEmpty { forYou }
        if !allowedMixes.isEmpty { mixes }
        if !artists.isEmpty { newArtists }
        if home.forYou.isEmpty && home.mixes.isEmpty {
            if home.isLoadingRecommendations {
                loading
            } else if home.recommendationsFailed {
                failure
            }
        }
    }

    private var newReleases: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Nouvelles sorties")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(followed.releases) { release in
                        NavigationLink(value: CollectionDetailViewModel.Kind.album(release.album)) {
                            ArtworkCard(title: release.album.title, subtitle: release.album.artistName,
                                        artworkURL: release.album.artworkURL)
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollClipDisabled()
        }
    }

    /// Columns of four rows, to show many titles without a long scroll.
    private var forYou: some View {
        let suggestions = suggestions
        let tracks = suggestions.map(\.track)
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Pour toi", action: ("Tout lire", { player.play(tracks, startAt: 0) }))
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHGrid(rows: Array(repeating: GridItem(.fixed(60), spacing: 8), count: min(4, tracks.count)),
                          spacing: 12) {
                    ForEach(Array(suggestions.enumerated()), id: \.element.id) { index, suggestion in
                        Button { player.play(tracks, startAt: index) } label: { row(suggestion) }
                            .buttonStyle(PressableButtonStyle(scale: 0.98))
                            .trackActions(suggestion.track, isRecommendation: true)
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollClipDisabled()
        }
    }

    private func row(_ suggestion: Recommender.Suggestion) -> some View {
        let track = suggestion.track
        let isCurrent = player.track?.id == track.id
        return HStack(spacing: 12) {
            ArtworkView(url: track.artworkURL, size: 54)
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.melo(.subheadline, weight: .semibold))
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                Text(track.artistName)
                    .font(.melo(.caption))
                    .foregroundStyle(Palette.textSecondary)
                Text("Proche de \(suggestion.reason)")
                    .font(.melo(.caption2))
                    .foregroundStyle(Palette.accent)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .frame(width: 290, height: 60)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var mixes: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Tes mixes")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(allowedMixes) { mix in
                        Button { player.play(mix.tracks, startAt: 0) } label: {
                            ArtworkCard(title: String(localized: "Mix \(mix.artist)"), subtitle: mix.subtitle,
                                        artworkURL: nil, mosaic: mix.artworkURLs, size: 164)
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollClipDisabled()
        }
    }

    private var newArtists: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Artistes à découvrir")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(artists) { track in
                        if let route = ArtistRoute(track) {
                            NavigationLink(value: route) {
                                ArtworkCard(title: route.name, subtitle: String(localized: "Artiste"),
                                            artworkURL: track.artworkURL, size: 104, circular: true)
                            }
                            .buttonStyle(PressableButtonStyle())
                            .contextMenu {
                                Button { blocklist.blockArtist(of: track) } label: {
                                    Label("Ne plus recommander", systemImage: "hand.thumbsdown")
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollClipDisabled()
        }
    }

    private var loading: some View {
        HStack(spacing: 8) {
            LoadingDots()
            Text("Préparation de tes recommandations…")
                .font(.melo(.footnote))
                .foregroundStyle(Palette.textSecondary)
        }
        .padding(.horizontal, 16)
    }

    private var failure: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Impossible de charger tes recommandations. Vérifie ta connexion.")
                .font(.subheadline)
                .foregroundStyle(Palette.textSecondary)
            Button("Réessayer") { Task { await home.loadRecommendations(force: true) } }
                .buttonStyle(MeloButtonStyle(primary: false))
        }
        .padding(.horizontal, 16)
    }
}
