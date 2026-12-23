import SwiftUI

/// "Hors ligne" section of the settings: space used, Wi-Fi only, delete everything.
struct DownloadSettingsSection: View {
    @Environment(OfflineStore.self) private var offline
    @State private var usage: Int64?
    @State private var isConfirmingRemoval = false

    var body: some View {
        @Bindable var offline = offline
        Section {
            Toggle("Télécharger en Wi-Fi seulement", isOn: $offline.wifiOnly)
            NavigationLink { DownloadsView() } label: {
                LabeledContent("Téléchargements") {
                    Text(usage.map { $0.formatted(.byteCount(style: .file)) } ?? "…")
                }
            }
            Button("Supprimer tous les téléchargements", role: .destructive) { isConfirmingRemoval = true }
                .disabled(offline.states.isEmpty)
                .confirmationDialog("Supprimer tous les téléchargements ?", isPresented: $isConfirmingRemoval,
                                    titleVisibility: .visible) {
                    Button("Tout supprimer", role: .destructive) { offline.removeAll() }
                } message: {
                    Text("Les titres restent dans tes playlists et tes favoris.")
                }
        } header: {
            Text("Hors ligne")
        }
        .task(id: offline.downloadedIDs.count) {
            usage = await offline.downloadSizes().values.reduce(0, +)
        }
    }
}

/// Every download: in progress, failed (retry) and finished, with its size.
struct DownloadsView: View {
    enum SortOrder: String, CaseIterable, Identifiable {
        case size, title
        var id: String { rawValue }
        var label: LocalizedStringKey {
            switch self {
            case .size: "Taille"
            case .title: "Titre"
            }
        }
    }

    @Environment(OfflineStore.self) private var offline
    @Environment(LibraryRepository.self) private var library
    @Environment(PlayerViewModel.self) private var player
    @State private var sizes: [String: Int64] = [:]
    @State private var order: SortOrder = .size

    var body: some View {
        let known = knownTracks()
        let inProgress = tracks(known) { $0.isInProgress }
        let failed = tracks(known) { $0 == .failed }
        let downloaded = sorted(tracks(known) { $0 == .downloaded })
        Group {
            if offline.states.isEmpty {
                StateView(kind: .empty(symbol: "arrow.down.circle", title: "Aucun téléchargement",
                                       message: "Télécharge un titre, un album ou une playlist depuis son menu."))
            } else {
                List {
                    if !inProgress.isEmpty { inProgressSection(inProgress) }
                    if !failed.isEmpty { failedSection(failed) }
                    if !downloaded.isEmpty { downloadedSection(downloaded) }
                }
                .meloListStyle()
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Picker("Trier", selection: $order) {
                                ForEach(SortOrder.allCases) { Text($0.label).tag($0) }
                            }
                        } label: {
                            Image(systemName: "arrow.up.arrow.down.circle")
                        }
                        .accessibilityLabel(Text("Trier"))
                    }
                }
            }
        }
        .background { ThemeBackground() }
        .navigationTitle("Téléchargements")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: offline.downloadedIDs.count) { sizes = await offline.downloadSizes() }
    }

    // MARK: - Sections

    private func inProgressSection(_ tracks: [Track]) -> some View {
        Section {
            if !offline.canDownload {
                Label("En attente du Wi-Fi", systemImage: "wifi.exclamationmark")
                    .font(.footnote)
                    .foregroundStyle(Palette.textSecondary)
                    .meloRow()
            }
            ForEach(tracks) { track in
                HStack(spacing: 12) {
                    title(track)
                    if case .downloading(let value) = offline.state(of: track.id) {
                        ProgressView(value: value).frame(width: 70)
                    }
                    Button { offline.cancel([track.id]) } label: { Image(systemName: "xmark.circle") }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(Text("Annuler le téléchargement"))
                }
                .meloRow()
            }
        } header: {
            Text("En cours")
        }
    }

    private func failedSection(_ tracks: [Track]) -> some View {
        Section {
            Button { offline.download(tracks) } label: {
                Label("Tout relancer", systemImage: "arrow.clockwise")
            }
            .meloRow()
            ForEach(tracks) { track in
                HStack(spacing: 12) {
                    title(track)
                    Button { offline.download([track]) } label: { Image(systemName: "arrow.clockwise.circle") }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(Text("Relancer le téléchargement"))
                }
                .meloRow()
            }
            .onDelete { offsets in offline.remove(offsets.map { tracks[$0].id }) }
        } header: {
            Text("En échec")
        }
    }

    private func downloadedSection(_ tracks: [Track]) -> some View {
        Section {
            ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                Button { player.play(tracks, startAt: index) } label: {
                    HStack(spacing: 12) {
                        title(track)
                        if let size = sizes[track.id] {
                            Text(size.formatted(.byteCount(style: .file)))
                                .font(.melo(.caption))
                                .foregroundStyle(Palette.textSecondary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .meloRow()
            }
            .onDelete { offsets in offline.remove(offsets.map { tracks[$0].id }) }
        } header: {
            Text("Téléchargés")
        }
    }

    private func title(_ track: Track) -> some View {
        HStack(spacing: 12) {
            ArtworkView(url: track.artworkURL, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                Text(track.artistName).font(.melo(.caption)).foregroundStyle(Palette.textSecondary).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Data

    /// Older downloads were saved without their title: look for it in the library.
    private func knownTracks() -> [String: Track] {
        var known = offline.tracks
        guard offline.states.keys.contains(where: { known[$0] == nil }) else { return known }
        let stored = library.favorites.map(\.track) + library.playlists.flatMap { $0.entries.map(\.track) }
            + library.history.map(\.track)
        for track in stored where known[track.id] == nil { known[track.id] = track }
        return known
    }

    private func tracks(_ known: [String: Track], where matches: (OfflineStore.State) -> Bool) -> [Track] {
        offline.states.filter { matches($0.value) }.keys
            .map { known[$0] ?? Track(id: $0, title: String(localized: "Titre inconnu"), artistName: "") }
            .sorted { ($0.title, $0.id) < ($1.title, $1.id) }
    }

    private func sorted(_ tracks: [Track]) -> [Track] {
        guard order == .size else { return tracks }
        return tracks.sorted { (sizes[$0.id] ?? 0) > (sizes[$1.id] ?? 0) }
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    NavigationStack { DownloadsView() }.meloEnvironment(environment)
}
