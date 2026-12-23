import SwiftUI

/// Library tab: liked songs, history, recap, then playlists.
struct LibraryView: View {
    @Environment(LibraryViewModel.self) private var library
    @Environment(AppEnvironment.self) private var environment
    @AppStorage("library.order") private var order: LibraryOrder = .recent
    @State private var isImporting = false
    @State private var playlistToDelete: StoredPlaylist?

    var body: some View {
        @Bindable var library = library
        NavigationStack {
            List {
                NavigationLink { FavoritesView() } label: {
                    CollectionRow(title: String(localized: "Titres likés"),
                                  detail: String(localized: "\(library.count(for: .favorites)) titres")) {
                        LikedArtwork(size: 52)
                    }
                }
                .meloRow()
                NavigationLink { HistoryView() } label: {
                    CollectionRow(title: String(localized: "Historique"),
                                  detail: String(localized: "\(library.count(for: .history)) écoutes")) {
                        HistoryArtwork(size: 52)
                    }
                }
                .meloRow()
                NavigationLink { RecapView() } label: {
                    CollectionRow(title: String(localized: "Récap d'écoute"),
                                  detail: String(localized: "Top titres, artistes, heures")) {
                        Image(systemName: "chart.bar.fill")
                            .font(.title2)
                            .foregroundStyle(Palette.accent)
                            .frame(width: 52, height: 52)
                            .meloPanel(fill: Palette.field)
                    }
                }
                .meloRow()

                SectionHeader(title: "Playlists")
                    .padding(.horizontal, -16)
                    .padding(.top, 16)
                    .meloRow(top: 8, bottom: 8)

                HStack(spacing: 10) {
                    Button { library.startCreatingPlaylist() } label: {
                        Label("Nouvelle", systemImage: "plus").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(MeloButtonStyle(primary: false))
                    Button { isImporting = true } label: {
                        Label("Importer", systemImage: "square.and.arrow.down").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(MeloButtonStyle())
                }
                .meloRow(top: 4, bottom: 10, trailing: 16)

                if library.playlists.isEmpty {
                    Text("Aucune playlist. Crée-en une ou importe-la depuis YouTube, Spotify, Deezer, Apple Music ou SoundCloud.")
                        .font(.footnote)
                        .foregroundStyle(Palette.textSecondary)
                        .meloRow()
                }

                ForEach(order.arrange(library.playlists)) { playlist in
                    row(playlist)
                }
            }
            .meloListStyle()
            .navigationTitle("Bibliothèque")
            .navigationDestination(for: StoredPlaylist.self) { LocalPlaylistView(playlist: $0) }
            .musicDestinations()
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Picker("Trier les playlists", selection: $order) {
                            ForEach(LibraryOrder.allCases) { Text($0.label).tag($0) }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                    }
                    .accessibilityLabel(Text("Trier les playlists"))
                }
            }
            .sheet(isPresented: $isImporting) {
                ImportPlaylistView().meloEnvironment(environment)
            }
            .alert("Nouvelle playlist", isPresented: $library.isCreatingPlaylist) {
                TextField("Nom", text: $library.newPlaylistName)
                Button("Créer") { library.createPlaylist() }
                Button("Annuler", role: .cancel) {}
            }
            .alert("Renommer la playlist", isPresented: Binding(
                get: { library.playlistToRename != nil },
                set: { if !$0 { library.playlistToRename = nil } }
            )) {
                TextField("Nom", text: $library.renameText)
                Button("Renommer") { library.confirmRename() }
                Button("Annuler", role: .cancel) {}
            }
            .alert("Supprimer la playlist ?", isPresented: Binding(
                get: { playlistToDelete != nil },
                set: { if !$0 { playlistToDelete = nil } }
            ), presenting: playlistToDelete) { playlist in
                Button("Supprimer", role: .destructive) { library.delete(playlist) }
                Button("Annuler", role: .cancel) {}
            } message: { playlist in
                Text("« \(playlist.name) » sera supprimée. Tes titres likés ne changent pas.")
            }
        }
    }

    private func row(_ playlist: StoredPlaylist) -> some View {
        NavigationLink(value: playlist) {
            PlaylistRow(playlist: playlist)
        }
        .meloRow()
        .contextMenu {
            pinButton(playlist)
            Button { library.startRenaming(playlist) } label: { Label("Renommer", systemImage: "pencil") }
            Button(role: .destructive) { playlistToDelete = playlist } label: { Label("Supprimer", systemImage: "trash") }
        }
        .swipeActions(edge: .leading) {
            pinButton(playlist).tint(.orange)
        }
        .swipeActions {
            // No destructive role: it would hide the row before the confirmation.
            Button { playlistToDelete = playlist } label: { Label("Supprimer", systemImage: "trash") }
                .tint(.red)
            Button { library.startRenaming(playlist) } label: { Label("Renommer", systemImage: "pencil") }
                .tint(.gray)
        }
    }

    private func pinButton(_ playlist: StoredPlaylist) -> some View {
        Button { withAnimation { library.library.togglePin(playlist) } } label: {
            playlist.isPinned
                ? Label("Détacher", systemImage: "pin.slash")
                : Label("Épingler", systemImage: "pin")
        }
    }
}

/// Row of the fixed collections (liked songs, history).
private struct CollectionRow<Artwork: View>: View {
    let title: String
    let detail: String
    @ViewBuilder let artwork: () -> Artwork

    var body: some View {
        HStack(spacing: 12) {
            artwork()
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.body.weight(.semibold)).lineLimit(1)
                Text(detail).font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

struct PlaylistRow: View {
    let playlist: StoredPlaylist
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
        HStack(spacing: 12) {
            PlaylistMosaicView(urls: playlist.artworkURLs, size: 52)

            VStack(alignment: .leading, spacing: 3) {
                Text(playlist.name).font(.body.weight(.semibold)).lineLimit(1)
                HStack(spacing: 5) {
                    if playlist.isPinned {
                        Image(systemName: "pin.fill").font(.caption2).foregroundStyle(Palette.accent)
                            .accessibilityLabel(Text("Épinglée"))
                    }
                    Text("Playlist · \(playlist.trackCount) titres")
                        .font(.melo(.caption))
                        .foregroundStyle(Palette.textSecondary)
                }
            }
        }
        .padding(.vertical, appearance.listDensity.rowPadding)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    LibraryView().meloEnvironment(AppEnvironment.preview())
}
