import SwiftUI

/// A user playlist: play, reorder, select, edit, delete.
struct LocalPlaylistView: View {
    let playlist: StoredPlaylist

    @Environment(LibraryRepository.self) private var library
    @Environment(PlayerViewModel.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing = false
    @State private var isSelecting = false
    @State private var isConfirmingDelete = false
    @State private var editMode: EditMode = .inactive
    @State private var filter = ""
    @State private var onlyDownloaded = false
    @State private var order: PlaylistTools.SortOrder = .custom
    @State private var duplicatesRemoved: Int?
    @State private var export: ExportFile?
    @State private var isSyncing = false
    @Environment(AppEnvironment.self) private var environment
    @Environment(OfflineStore.self) private var offline

    struct ExportFile: Identifiable {
        let id = UUID()
        let url: URL
    }

    var body: some View {
        let entries = playlist.sortedEntries
        let tracks = entries.map(\.track)
        let rows = PlaylistTools.arrange(
            entries.enumerated().map { .init(index: $0.offset, track: $0.element.track, addedAt: $0.element.addedAt) },
            order: order, filter: filter)
            .filter { !onlyDownloaded || offline.state(of: $0.track.id) == .downloaded }
        let shown = rows.map(\.track)
        let canReorder = order == .custom && !onlyDownloaded && filter.trimmingCharacters(in: .whitespaces).isEmpty
        let duplicateCount = library.duplicateEntries(in: playlist).count
        List {
            CollectionHeader(title: playlist.name, subtitle: playlist.details ?? "",
                             detail: detail(count: tracks.count),
                             artworkURL: nil, customArtwork: AnyView(PlaylistCover(playlist: playlist, size: 230)),
                             tracks: shown)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

            if entries.isEmpty {
                Text("Cette playlist est vide. Ajoute des titres depuis la recherche avec un appui long.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.textSecondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .meloPanel()
                    .meloRow()
            } else if rows.isEmpty {
                Text(onlyDownloaded ? "Aucun titre téléchargé à afficher." : "Aucun titre ne correspond à « \(filter) ».")
                    .font(.melo(.caption))
                    .foregroundStyle(Palette.textSecondary)
                    .meloRow()
            }

            ForEach(Array(rows.enumerated()), id: \.element.index) { position, row in
                let entry = entries[row.index]
                Button { player.play(shown, startAt: position) } label: {
                    TrackRow(track: row.track)
                }
                .buttonStyle(.plain)
                .trackActions(row.track, removal: ("Retirer de la playlist", {
                    library.removeEntries([entry], from: playlist)
                }))
                .meloRow()
            }
            .onMove(perform: canReorder ? { library.moveEntries(in: playlist, fromOffsets: $0, toOffset: $1) } : nil)
            .onDelete { offsets in
                library.removeEntries(offsets.map { entries[rows[$0].index] }, from: playlist)
            }
        }
        .searchable(text: $filter, prompt: Text("Chercher dans la playlist"))
        .meloCollectionStyle(artworkURL: playlist.artworkURLs.first)
        .environment(\.editMode, $editMode)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if editMode.isEditing {
                    Button("OK") { withAnimation { editMode = .inactive } }
                } else {
                    optionsMenu(tracks: tracks, duplicateCount: duplicateCount)
                }
            }
        }
        .confirmationDialog("Supprimer « \(playlist.name) » ?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) {
                dismiss()
                library.deletePlaylist(playlist)
            }
        } message: {
            Text("Les titres ne sont pas supprimés de tes favoris.")
        }
        .alert("Doublons retirés", isPresented: Binding(get: { duplicatesRemoved != nil }, set: { if !$0 { duplicatesRemoved = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("\(duplicatesRemoved ?? 0) titres en double ont été retirés (la première occurrence est gardée).")
        }
        .modifier(PlaylistSheets(playlist: playlist, export: $export, isSyncing: $isSyncing,
                                 isEditing: $isEditing, isSelecting: $isSelecting))
    }

    private func optionsMenu(tracks: [Track], duplicateCount: Int) -> some View {
        Menu {
            Picker(selection: $order) {
                ForEach(PlaylistTools.SortOrder.allCases) { Text($0.label).tag($0) }
            } label: {
                Label("Trier", systemImage: "arrow.up.arrow.down.circle")
            }
            .pickerStyle(.menu)
            Toggle(isOn: $onlyDownloaded) {
                Label("Téléchargés seulement", systemImage: "line.3.horizontal.decrease.circle")
            }
            Button { isSelecting = true } label: { Label("Sélectionner", systemImage: "checkmark.circle") }
                .disabled(tracks.isEmpty)
            Button {
                withAnimation { order = .custom; filter = ""; onlyDownloaded = false; editMode = .active }
            } label: {
                Label("Réorganiser", systemImage: "arrow.up.arrow.down")
            }
            .disabled(tracks.count < 2)
            Button {
                duplicatesRemoved = library.removeDuplicates(in: playlist)
            } label: {
                Label(duplicateCount > 0 ? "Retirer les doublons (\(duplicateCount))" : "Aucun doublon",
                      systemImage: "square.on.square")
            }
            .disabled(duplicateCount == 0)
            Menu {
                ForEach(PlaylistTools.ExportFormat.allCases) { format in
                    Button(format.label) { export = makeExport(tracks, format: format) }
                }
            } label: {
                Label("Exporter", systemImage: "square.and.arrow.up")
            }
            .disabled(tracks.isEmpty)
            secondaryOptions(tracks: tracks)
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .accessibilityLabel(Text("Options de la playlist"))
    }

    @ViewBuilder private func secondaryOptions(tracks: [Track]) -> some View {
        Button { isEditing = true } label: { Label("Modifier", systemImage: "pencil") }
        if playlist.sourceLink != nil {
            Button { isSyncing = true } label: {
                Label("Synchroniser avec la source", systemImage: "arrow.triangle.2.circlepath")
            }
        }
        // The downloads are started by `LaunchTasks`.
        Toggle(isOn: Binding(get: { playlist.autoDownload }, set: { library.setAutoDownload($0, of: playlist) })) {
            Label("Toujours télécharger", systemImage: "arrow.down.circle.dotted")
        }
        DownloadListButtons(tracks: tracks, offline: offline)
        Button { player.addToQueue(tracks) } label: {
            Label("Ajouter à la file", systemImage: "text.badge.plus")
        }
        Divider()
        Button(role: .destructive) { isConfirmingDelete = true } label: {
            Label("Supprimer la playlist", systemImage: "trash")
        }
    }

    /// Writes the export to a temporary file so it is shared with a proper name and extension.
    private func makeExport(_ tracks: [Track], format: PlaylistTools.ExportFormat) -> ExportFile? {
        let text = PlaylistTools.export(tracks, name: playlist.name, format: format)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(PlaylistTools.fileName(for: playlist.name, format: format))
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            return ExportFile(url: url)
        } catch {
            return nil
        }
    }

    private func detail(count: Int) -> String {
        let minutes = Int(playlist.totalDuration / 60)
        let countText = String(localized: "\(count) titres")
        guard minutes > 0 else { return countText }
        let durationText = minutes >= 60
            ? String(localized: "\(minutes / 60) h \(minutes % 60) min")
            : String(localized: "\(minutes) min")
        return "\(countText) · \(durationText)"
    }
}

/// Kept apart: a longer modifier chain is slow to compile.
private struct PlaylistSheets: ViewModifier {
    let playlist: StoredPlaylist
    @Binding var export: LocalPlaylistView.ExportFile?
    @Binding var isSyncing: Bool
    @Binding var isEditing: Bool
    @Binding var isSelecting: Bool
    @Environment(AppEnvironment.self) private var environment
    @Environment(LibraryRepository.self) private var library

    func body(content: Content) -> some View {
        content
            .sheet(item: $export) { file in
                ShareSheet(items: [file.url]).ignoresSafeArea()
            }
            .sheet(isPresented: $isSyncing) {
                ImportPlaylistView(syncing: playlist).meloEnvironment(environment)
            }
            .sheet(isPresented: $isEditing) {
                PlaylistEditSheet(playlist: playlist).meloEnvironment(environment)
            }
            .sheet(isPresented: $isSelecting) {
                let entries = playlist.sortedEntries
                TrackSelectionSheet(tracks: entries.map(\.track), removalLabel: "Retirer de la playlist") { positions in
                    library.removeEntries(positions.map { entries[$0] }, from: playlist)
                }
                .meloEnvironment(environment)
            }
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    NavigationStack {
        LocalPlaylistView(playlist: environment.library.playlists[0])
    }
    .meloEnvironment(environment)
}
