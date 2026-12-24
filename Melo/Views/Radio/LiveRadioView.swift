import SwiftUI

/// "En direct" tab: favourite stations, then the directory by country, genre or name.
struct LiveRadioView: View {
    /// Everything that starts a new search.
    private struct Request: Equatable {
        var query = ""
        var country: String
        var tag: String?
        var attempt = 0
    }

    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance
    @State private var query = ""
    @State private var request = Request(country: RadioStore.shared.countryCode)
    @State private var stations: [RadioStation] = []
    @State private var hasMore = false
    @State private var offset = 0
    @State private var isLoading = true
    @State private var isLoadingMore = false
    @State private var errorMessage: String?

    private let store = RadioStore.shared
    private static let countries = ["FR", "BE", "CH", "LU", "CA", "DE", "AT", "NL", "GB", "IE", "US", "ES", "PT", "IT",
                                    "DK", "SE", "NO", "FI", "PL", "CZ", "GR", "RO", "TR", "MA", "DZ", "TN", "SN", "CI",
                                    "BR", "AR", "MX", "JP", "KR", "AU"]

    var body: some View {
        NavigationStack {
            List {
                genres
                if request.query.isEmpty, request.tag == nil, !store.favorites.isEmpty {
                    Section {
                        ForEach(store.favorites) { row($0) }
                    } header: {
                        header(L("Mes stations"))
                    }
                }
                Section { results } header: { header(countryTitle(request.country)) }
            }
            .meloListStyle()
            .navigationTitle(L("En direct"))
            .searchable(text: $query, prompt: L("Nom d'une station"))
            .autocorrectionDisabled()
            .onChange(of: query) { _, text in request.query = text.trimmingCharacters(in: .whitespaces) }
            .onChange(of: request.country) { _, code in store.countryCode = code }
            .task(id: request) { await load() }
            .toolbar { ToolbarItem(placement: .primaryAction) { countryMenu } }
        }
    }

    // MARK: - Filters

    private var genres: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(RadioGenre.all(for: appearance.skin)) { genre in
                    let isSelected = request.tag == genre.tag
                    Chip(text: Text(genre.title), isSelected: isSelected) {
                        request.tag = isSelected ? nil : genre.tag
                    }
                }
            }
            .padding(.trailing, 16)
        }
        .meloRow(trailing: 0)
    }

    private var countryMenu: some View {
        Menu {
            Picker(L("Pays"), selection: $request.country) {
                Text(L("Tous les pays")).tag("")
                ForEach(countryCodes, id: \.self) { Text(countryTitle($0)).tag($0) }
            }
        } label: {
            Image(systemName: "globe")
        }
        .accessibilityLabel(Text(L("Pays")))
    }

    /// The country of the iPhone may be missing from the list.
    private var countryCodes: [String] {
        let current = request.country
        let codes = current.isEmpty || Self.countries.contains(current) ? Self.countries : [current] + Self.countries
        return codes.sorted { countryTitle($0).localizedStandardCompare(countryTitle($1)) == .orderedAscending }
    }

    private func countryTitle(_ code: String) -> String {
        code.isEmpty ? L("Tous les pays") : Locale.current.localizedString(forRegionCode: code) ?? code
    }

    private func header(_ title: String) -> some View {
        SectionHeader(title: LocalizedStringKey(title)).padding(.horizontal, -16)
    }

    // MARK: - Stations

    @ViewBuilder private var results: some View {
        if let errorMessage {
            StateView(kind: .error(errorMessage, retry: { request.attempt += 1 })).meloRow()
        } else if isLoading {
            ProgressView().frame(maxWidth: .infinity).padding().meloRow()
        } else if stations.isEmpty {
            Text(L("Aucune station trouvée.")).foregroundStyle(Palette.textSecondary).meloRow()
            if !request.country.isEmpty {
                Button(L("Chercher dans tous les pays")) { request.country = "" }.meloRow()
            }
        } else {
            ForEach(stations) { row($0) }
            if hasMore {
                Button(L("Plus de stations")) { loadMore() }
                    .frame(maxWidth: .infinity)
                    .disabled(isLoadingMore)
                    .meloRow()
            }
        }
    }

    private func row(_ station: RadioStation) -> some View {
        let isCurrent = player.track?.id == RadioID.wrap(station.id)
        let isFavorite = store.isFavorite(station.id)
        return HStack(spacing: 12) {
            Button { play(station, isCurrent: isCurrent) } label: {
                HStack(spacing: 12) {
                    ArtworkView(url: station.artworkURL, size: 48, placeholderSymbol: "antenna.radiowaves.left.and.right")
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: station.name)
                            .font(.body.weight(.medium))
                            .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                        if isCurrent, let error = player.errorMessage {
                            Text(verbatim: error).font(.caption).foregroundStyle(.orange)
                        } else {
                            Text(verbatim: station.details).font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
                        }
                    }
                    .lineLimit(1)
                    Spacer(minLength: 0)
                    if isCurrent, player.isLoading {
                        LoadingDots()
                    } else if isCurrent {
                        NowPlayingIndicator(isAnimating: player.isPlaying)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isCurrent ? .isSelected : [])
            Button {
                store.toggle(station)
                player.service.refreshLikeState()
            } label: {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .foregroundStyle(isFavorite ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(isFavorite ? L("Retirer de mes stations") : L("Ajouter à mes stations")))
        }
        .meloRow()
    }

    private func play(_ station: RadioStation, isCurrent: Bool) {
        RadioRegistry.shared.remember([station])
        if isCurrent { player.togglePlayPause() } else { player.play([station.track]) }
    }

    // MARK: - Loading

    private func load() async {
        let request = request
        isLoading = true
        errorMessage = nil
        // Waits for the end of the typing.
        if !request.query.isEmpty { try? await Task.sleep(for: .milliseconds(400)) }
        guard !Task.isCancelled else { return }
        do {
            let page = try await RadioDirectory().search(query: request.query, countryCode: request.country, tag: request.tag)
            guard !Task.isCancelled else { return }
            stations = unique(page.stations, after: [])
            hasMore = page.hasMore
            offset = RadioDirectory.pageSize
        } catch {
            guard !Task.isCancelled else { return }
            stations = []
            hasMore = false
            errorMessage = MusicSourceError.from(error).errorDescription ?? ""
        }
        isLoading = false
    }

    private func loadMore() {
        let current = request
        isLoadingMore = true
        Task {
            defer { isLoadingMore = false }
            guard let page = try? await RadioDirectory().search(query: current.query, countryCode: current.country,
                                                                tag: current.tag, offset: offset),
                  current == request else { return }
            stations += unique(page.stations, after: stations)
            hasMore = page.hasMore
            offset += RadioDirectory.pageSize
        }
    }

    private func unique(_ new: [RadioStation], after known: [RadioStation]) -> [RadioStation] {
        var seen = Set(known.map(\.id))
        return new.filter { seen.insert($0.id).inserted }
    }
}

/// "EN DIRECT" badge of the full player, in place of the seek bar.
struct LiveBadge: View {
    let isPlaying: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "dot.radiowaves.left.and.right")
                .symbolEffect(.variableColor.iterative, isActive: isPlaying && !reduceMotion)
            Text(L("EN DIRECT"))
        }
        .font(.melo(.subheadline, weight: .bold))
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Color(hex: 0xC41D0C), in: Capsule())
        .opacity(isPlaying ? 1 : 0.6)
        .frame(height: 60)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    LiveRadioView().meloEnvironment(AppEnvironment.preview())
}
