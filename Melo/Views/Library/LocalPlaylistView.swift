import SwiftUI

/// A user playlist: play, reorder, remove, rename, delete.
struct LocalPlaylistView: View {
    let playlist: StoredPlaylist

    @Environment(LibraryRepository.self) private var library
    @Environment(PlayerViewModel.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var isRenaming = false
    @State private var renameText = ""
    @State private var isConfirmingDelete = false
    @State private var editMode: EditMode = .inactive

    var body: some View {
 let entries = playlist.sortedEntries
 let tracks = entries.map(\.track)
 List {
     CollectionHeader(title: playlist.name, subtitle: "",
 detail: detail(count: tracks.count),
        artworkURL: nil, mosaic: playlist.artworkURLs, tracks: tracks)
  .listRowSeparator(.hidden)
  .listRowInsets(EdgeInsets())

     if entries.isEmpty {
  Text("Cette playlist est vide. Ajoute des titres depuis la recherche avec un appui long.")
      .font(.subheadline)
      .foregroundStyle(.secondary)
      .listRowSeparator(.hidden)
     }

     ForEach(Array(entries.enumerated()), id: \.element.persistentModelID) { index, entry in
  Button { player.play(tracks, startAt: index) } label: {
      TrackRow(track: entry.track)
  }
  .buttonStyle(.plain)
  .trackActions(entry.track, removal: ("Retirer de la playlist", {
      library.removeEntries([entry], from: playlist)
  }))
     }
     .onMove { library.moveEntries(in: playlist, fromOffsets: $0, toOffset: $1) }
     .onDelete { offsets in
  library.removeEntries(offsets.map { entries[$0] }, from: playlist)
     }
 }
 .listStyle(.plain)
 .environment(\.editMode, $editMode)
 .navigationBarTitleDisplayMode(.inline)
 .toolbar {
     ToolbarItemGroup(placement: .primaryAction) {
  if editMode.isEditing {
      Button("OK") { withAnimation { editMode = .inactive } }
  } else {
      Menu {
   Button { withAnimation { editMode = .active } } label: {
Label("Réorganiser", systemImage: "arrow.up.arrow.down")
   }
   .disabled(entries.count < 2)
   Button {
renameText = playlist.name
isRenaming = true
   } label: {
Label("Renommer", systemImage: "pencil")
   }
   Button { player.addToQueue(tracks) } label: {
Label("Ajouter à la file", systemImage: "text.badge.plus")
   }
   Divider()
   Button(role: .destructive) { isConfirmingDelete = true } label: {
Label("Supprimer la playlist", systemImage: "trash")
   }
      } label: {
   Image(systemName: "ellipsis.circle")
      }
      .accessibilityLabel(Text("Options de la playlist"))
  }
     }
 }
 .alert("Renommer la playlist", isPresented: $isRenaming) {
     TextField("Nom", text: $renameText)
     Button("Renommer") { library.renamePlaylist(playlist, to: renameText) }
     Button("Annuler", role: .cancel) {}
 }
 .confirmationDialog("Supprimer « \(playlist.name) » ?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
     Button("Supprimer", role: .destructive) {
  dismiss()
  library.deletePlaylist(playlist)
     }
 } message: {
     Text("Les titres ne sont pas supprimés de tes favoris.")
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

#Preview {
    let environment = AppEnvironment.preview()
    NavigationStack {
 LocalPlaylistView(playlist: environment.library.playlists[0])
    }
    .environment(environment.appearance)
    .environment(environment.playerViewModel)
    .environment(environment.library)
}
