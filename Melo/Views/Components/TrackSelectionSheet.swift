import SwiftUI

/// Picks several tracks of a list, then adds, downloads or removes them together.
struct TrackSelectionSheet: View {
    let tracks: [Track]
    let removalLabel: LocalizedStringKey
    /// Receives positions in `tracks`: a playlist can contain the same track twice.
    let remove: ([Int]) -> Void

    @Environment(AppEnvironment.self) private var environment
    @Environment(OfflineStore.self) private var offline
    @Environment(\.dismiss) private var dismiss
    @State private var selection = Set<Int>()
    @State private var isPickingPlaylist = false
    @State private var isConfirmingRemoval = false

    private var positions: [Int] { selection.filter { tracks.indices.contains($0) }.sorted() }
    private var selectedTracks: [Track] { positions.map { tracks[$0] } }

    var body: some View {
        NavigationStack {
            List(selection: $selection) {
                ForEach(Array(tracks.enumerated()), id: \.offset) { _, track in
                    HStack(spacing: 12) {
                        ArtworkView(url: track.artworkURL, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(track.title).font(.subheadline.weight(.semibold))
                            Text(track.artistName).font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
                        }
                        .lineLimit(1)
                    }
                    .meloRow()
                }
            }
            .meloListStyle()
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Sélection : \(positions.count)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fermer") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button(positions.count == tracks.count ? "Aucun" : "Tout") {
                        selection = positions.count == tracks.count ? [] : Set(tracks.indices)
                    }
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button { isPickingPlaylist = true } label: { Image(systemName: "music.note.list") }
                        .accessibilityLabel(Text("Ajouter à une playlist"))
                        .disabled(positions.isEmpty)
                    Spacer()
                    Button {
                        offline.download(selectedTracks.filter(\.isDownloadable))
                        dismiss()
                    } label: { Image(systemName: "arrow.down.circle") }
                        .accessibilityLabel(Text("Télécharger"))
                        .disabled(!selectedTracks.contains(where: \.isDownloadable))
                    Spacer()
                    Button(role: .destructive) { isConfirmingRemoval = true } label: { Image(systemName: "trash") }
                        .accessibilityLabel(Text(removalLabel))
                        .disabled(positions.isEmpty)
                }
            }
            .confirmationDialog(removalLabel, isPresented: $isConfirmingRemoval, titleVisibility: .visible) {
                Button("Retirer (\(positions.count))", role: .destructive) {
                    let removed = positions
                    dismiss()
                    remove(removed)
                }
            }
            .sheet(isPresented: $isPickingPlaylist) {
                AddToPlaylistSheet(tracks: selectedTracks).meloEnvironment(environment)
            }
        }
    }
}
