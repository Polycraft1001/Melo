import SwiftUI

/// Lets the user pick a local playlist (or create one) for the given tracks.
struct AddToPlaylistSheet: View {
    let tracks: [Track]

    @Environment(LibraryRepository.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var newName = ""
    @State private var isCreating = false
    @State private var confirmation: String?

    var body: some View {
 NavigationStack {
     List {
  Section {
      Button {
   isCreating = true
      } label: {
   Label("Nouvelle playlist", systemImage: "plus")
      }
  }
  Section("Mes playlists") {
      ForEach(library.playlists) { playlist in
   Button {
library.add(tracks, to: playlist)
confirmation = playlist.name
Task {
    try? await Task.sleep(for: .milliseconds(600))
    dismiss()
}
   } label: {
HStack(spacing: 12) {
    PlaylistMosaicView(urls: playlist.artworkURLs, size: 44)
    VStack(alignment: .leading) {
 Text(playlist.name).foregroundStyle(.primary)
 Text("\(playlist.trackCount) titres").font(.caption).foregroundStyle(.secondary)
    }
    Spacer()
    if confirmation == playlist.name {
 Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint)
     .transition(.scale.combined(with: .opacity))
    }
}
   }
      }
  }
     }
     .navigationTitle("Ajouter à une playlist")
     .navigationBarTitleDisplayMode(.inline)
     .toolbar {
  ToolbarItem(placement: .cancellationAction) {
      Button("Annuler") { dismiss() }
  }
     }
     .alert("Nouvelle playlist", isPresented: $isCreating) {
  TextField("Nom", text: $newName)
  Button("Créer") {
      library.createPlaylist(named: newName, tracks: tracks)
      dismiss()
  }
  Button("Annuler", role: .cancel) {}
     }
     .animation(.default, value: confirmation)
 }
 .presentationDetents([.medium, .large])
    }
}
