import SwiftUI

/// Library tab: liked tracks, history, import, playlists.
struct LibraryView: View {
    @Environment(LibraryViewModel.self) private var library
    @Environment(AppEnvironment.self) private var environment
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

                ForEach(library.playlists) { playlist in
                    NavigationLink(value: playlist) {
                        PlaylistRow(playlist: playlist)
                    }
                    .meloRow()
                    .contextMenu {
                        Button { library.startRenaming(playlist) } label: { Label("Renommer", systemImage: "pencil") }
                        Button(role: .destructive) { playlistToDelete = playlist } label: { Label("Supprimer", systemImage: "trash") }
                    }
                    .swipeActions {
                        // No destructive role: it would hide the row before the confirmation.
                        Button { playlistToDelete = playlist } label: { Label("Supprimer", systemImage: "trash") }
                            .tint(.red)
                        Button { library.startRenaming(playlist) } label: { Label("Renommer", systemImage: "pencil") }
                            .tint(.gray)
                    }
                }
            }
            .meloListStyle()
            .navigationTitle("Bibliothèque")
            .navigationDestination(for: StoredPlaylist.self) { LocalPlaylistView(playlist: $0) }
            .musicDestinations()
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
}

/// Row with a custom artwork, a title and a monospaced detail line.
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
                Text("Playlist · \(playlist.trackCount) titres")
                    .font(.melo(.caption))
                    .foregroundStyle(Palette.textSecondary)
            }
        }
        .padding(.vertical, appearance.listDensity.rowPadding)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    LibraryView()
        .meloEnvironment(AppEnvironment.preview())
}
