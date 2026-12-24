import SwiftUI

/// Last played titles, laid out like an object of the theme: record crate, wall of posters,
/// menu of an arcade cabinet, stack of cassettes...
struct ThemedRecentShelf: View {
    let tracks: [Track]
    @Environment(PlayerViewModel.self) private var player

    /// Lists stay short: the history has its own page.
    private var firstTracks: [(offset: Int, element: Track)] { Array(tracks.prefix(6).enumerated()) }
    private var allTracks: [(offset: Int, element: Track)] { Array(tracks.enumerated()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Écoutés récemment")
            switch Theme.skin.stage {
            case .turntable: crate
            case .poster, .polaroid, .acid, .manga, .jazz, .woodblock: wall
            case .screen, .glitch: arcadeMenu
            case .monument, .drift, .warehouse, .metal: giantList
            case .cassette: tapes
            case .halo, .mirrorBall, .disc, .vapor, .cathedral: cards(circular: true)
            case .cover: cards(circular: false)
            }
        }
    }

    private func isCurrent(_ track: Track) -> Bool { player.track?.id == track.id }

    private func button(_ index: Int, _ track: Track, @ViewBuilder label: () -> some View) -> some View {
        Button { player.play(tracks, startAt: index) } label: { label() }
            .buttonStyle(PressableButtonStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "\(track.title), \(track.artistName)"))
            .accessibilityAddTraits(.isButton)
            .trackActions(track)
    }

    // MARK: - Layouts

    /// Records leaning in a crate: the ones on the sides turn away.
    private var crate: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: 4) {
                ForEach(allTracks, id: \.element.id) { index, track in
                    button(index, track) {
                        VStack(alignment: .leading, spacing: 8) {
                            ZStack(alignment: .leading) {
                                VinylDisc(size: 132).offset(x: 26)
                                ArtworkView(url: track.artworkURL, size: 140)
                                    .shadow(color: .black.opacity(0.4), radius: 5, x: 3)
                            }
                            .frame(width: 162, height: 140, alignment: .leading)
                            caption(track).frame(width: 140, alignment: .leading)
                        }
                    }
                    .scrollTransition(axis: .horizontal) { content, phase in
                        content
                            .rotation3DEffect(.degrees(phase.value * -38), axis: (x: 0, y: 1, z: 0))
                            .scaleEffect(1 - abs(phase.value) * 0.12)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 14)
        }
        .background(alignment: .bottom) {
            // Front board of the crate.
            Rectangle().fill(Palette.elevated).frame(height: 8)
        }
    }

    private var wall: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHGrid(rows: [GridItem(.fixed(150), spacing: 18), GridItem(.fixed(150), spacing: 18)], spacing: 18) {
                ForEach(allTracks, id: \.element.id) { index, track in
                    button(index, track) {
                        ZStack(alignment: .bottomLeading) {
                            ArtworkView(url: track.artworkURL, size: 146, cornerStyle: .square)
                            Text(track.title)
                                .font(.melo(.caption, weight: .bold))
                                .foregroundStyle(Palette.onAccent)
                                .lineLimit(1)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Palette.accentDeep)
                                .frame(maxWidth: 138, alignment: .leading)
                                .padding(4)
                        }
                        .overlay(Rectangle().strokeBorder(Palette.borderSoft, lineWidth: 2.5))
                        .background { Rectangle().fill(Palette.borderSoft).offset(x: 4, y: 4) }
                        .rotationEffect(.degrees([-2.5, 1.5, 2, -1][index % 4]))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .scrollClipDisabled()
    }

    private var arcadeMenu: some View {
        VStack(spacing: 0) {
            ForEach(firstTracks, id: \.element.id) { index, track in
                button(index, track) {
                    HStack(spacing: 10) {
                        Text(verbatim: isCurrent(track) ? "▶" : " ")
                            .foregroundStyle(Palette.accent)
                            .frame(width: 16)
                        Text(verbatim: String(format: "%02d", index + 1)).foregroundStyle(Palette.second)
                        Text(track.title).lineLimit(1)
                        Spacer(minLength: 8)
                        ArtworkView(url: track.artworkURL, size: 32, cornerStyle: .square)
                    }
                    .font(.melo(.subheadline, weight: .bold))
                    .textCase(.uppercase)
                    .padding(.horizontal, 12)
                    .frame(height: 46)
                    .background(isCurrent(track) ? Palette.wash : .clear)
                    .contentShape(Rectangle())
                }
            }
        }
        .padding(.vertical, 6)
        .meloPanel()
        .shadow(color: Palette.second.opacity(0.35), radius: 12)
        .padding(.horizontal, 16)
    }

    private var giantList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(firstTracks, id: \.element.id) { index, track in
                button(index, track) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(track.title)
                            .font(.system(size: 50, weight: .black).width(.compressed))
                            .textCase(.uppercase)
                            .foregroundStyle(isCurrent(track) ? Palette.accent : Color.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text(track.artistName)
                            .font(.melo(.caption2, weight: .bold))
                            .textCase(.uppercase)
                            .foregroundStyle(Palette.accent)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .frame(height: 54)
                    .contentShape(Rectangle())
                }
                Rectangle().fill(Palette.borderSoft).frame(height: 1)
            }
        }
        .padding(.horizontal, 16)
    }

    /// Side of each cassette, with its colored label.
    private var tapes: some View {
        VStack(spacing: 5) {
            ForEach(firstTracks, id: \.element.id) { index, track in
                button(index, track) {
                    HStack(spacing: 10) {
                        Rectangle().fill(index.isMultiple(of: 2) ? Palette.second : Palette.accentDeep).frame(width: 14)
                        Text(track.title).font(.melo(.subheadline, weight: .semibold)).lineLimit(1)
                        Spacer(minLength: 8)
                        Text(track.artistName)
                            .font(.melo(.caption2))
                            .foregroundStyle(Palette.textSecondary)
                            .lineLimit(1)
                            .frame(maxWidth: 110, alignment: .trailing)
                        if isCurrent(track) { CassetteReel(size: 20, isRunning: player.isPlaying) }
                    }
                    .padding(.trailing, 12)
                    .frame(height: 42)
                    .meloPanel(highlighted: isCurrent(track), shape: .rounded(5))
                }
                .padding(.leading, index.isMultiple(of: 3) ? 6 : 0)
            }
        }
        .padding(.horizontal, 16)
    }

    private func cards(circular: Bool) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: 14) {
                ForEach(allTracks, id: \.element.id) { index, track in
                    button(index, track) {
                        ArtworkCard(title: track.title, subtitle: track.artistName, artworkURL: track.artworkURL,
                                    size: circular ? 132 : 148, circular: circular)
                            .shadow(color: circular ? Palette.second.opacity(0.3) : .clear, radius: 10)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollClipDisabled()
    }

    private func caption(_ track: Track) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(track.title).font(.melo(.subheadline, weight: .semibold)).foregroundStyle(.primary)
            Text(track.artistName).font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
        }
        .lineLimit(1)
    }
}

#Preview {
    ThemedRecentShelf(tracks: PreviewData.tracks).meloEnvironment(AppEnvironment.preview())
}
