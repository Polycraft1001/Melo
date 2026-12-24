import SwiftUI

/// Library tab: liked songs, history, recap, automatic playlists, files, server, then playlists and folders.
struct LibraryView: View {
    @Environment(LibraryViewModel.self) private var library
    @Environment(AppEnvironment.self) private var environment
    @AppStorage("library.order") private var order: LibraryOrder = .recent
    @State private var isImporting = false
    @State private var playlistToDelete: StoredPlaylist?
    @State private var playlistToMove: StoredPlaylist?
    @State private var folderName = ""

    var body: some View {
        @Bindable var library = library
        NavigationStack {
            List {
                collections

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

                playlistRows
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
            .alert("Nouveau dossier", isPresented: Binding(
                get: { playlistToMove != nil },
                set: { if !$0 { playlistToMove = nil } }
            ), presenting: playlistToMove) { playlist in
                TextField("Nom", text: $folderName)
                Button("Créer") { library.library.move(playlist, toFolder: folderName) }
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

    @ViewBuilder private var collections: some View {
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
                SymbolArtwork(size: 52, symbol: "chart.bar.fill")
            }
        }
        .meloRow()
        NavigationLink { YearReviewView() } label: {
            CollectionRow(title: L("Ton année \(String(YearReviewView.year))"), detail: L("Ton année en musique")) {
                SymbolArtwork(size: 52, symbol: "sparkles")
            }
        }
        .meloRow()
        NavigationLink { BlindTestView() } label: {
            CollectionRow(title: "Blind test", detail: L("Reconnais les titres de tes playlists")) {
                SymbolArtwork(size: 52, symbol: "questionmark.circle.fill")
            }
        }
        .meloRow()
        NavigationLink { SmartPlaylistsView() } label: {
            CollectionRow(title: String(localized: "Playlists intelligentes"),
                          detail: String(localized: "Les plus écoutés, jamais écoutés…")) {
                SymbolArtwork(size: 52, symbol: "wand.and.stars")
            }
        }
        .meloRow()
        NavigationLink { LocalFilesView() } label: {
            CollectionRow(title: String(localized: "Fichiers locaux"),
                          detail: String(localized: "\(LocalMusicStore.shared.tracks.count) titres")) {
                SymbolArtwork(size: 52, symbol: "folder.fill")
            }
        }
        .meloRow()
        NavigationLink { ServerView() } label: {
            CollectionRow(title: String(localized: "Mon serveur"),
                          detail: ServerStore.shared.account?.baseURL.host() ?? String(localized: "Navidrome ou Jellyfin")) {
                SymbolArtwork(size: 52, symbol: "server.rack")
            }
        }
        .meloRow()
    }

    /// Folders first, then the playlists without a folder.
    @ViewBuilder private var playlistRows: some View {
        let playlists = order.arrange(library.playlists)
        ForEach(library.library.folders, id: \.self) { folder in
            let content = playlists.filter { $0.folder == folder }
            DisclosureGroup {
                ForEach(content) { row($0) }
            } label: {
                Label { Text("\(folder) (\(content.count))").font(.body.weight(.semibold)) } icon: {
                    Image(systemName: "folder").foregroundStyle(Palette.accent)
                }
                .padding(.vertical, 8)
            }
            .meloRow(trailing: 16)
        }
        ForEach(playlists.filter { $0.folder == nil }) { row($0) }
    }

    private func row(_ playlist: StoredPlaylist) -> some View {
        NavigationLink(value: playlist) {
            PlaylistRow(playlist: playlist)
        }
        .meloRow()
        .contextMenu {
            pinButton(playlist)
            folderMenu(playlist)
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

    private func folderMenu(_ playlist: StoredPlaylist) -> some View {
        Menu {
            ForEach(library.library.folders.filter { $0 != playlist.folder }, id: \.self) { folder in
                Button(folder) { withAnimation { library.library.move(playlist, toFolder: folder) } }
            }
            Button {
                folderName = ""
                playlistToMove = playlist
            } label: {
                Label("Nouveau dossier…", systemImage: "folder.badge.plus")
            }
            if playlist.folder != nil {
                Button { withAnimation { library.library.move(playlist, toFolder: nil) } } label: {
                    Label("Sortir du dossier", systemImage: "folder.badge.minus")
                }
            }
        } label: {
            Label("Mettre dans un dossier", systemImage: "folder")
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
            PlaylistCover(playlist: playlist, size: 52)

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
