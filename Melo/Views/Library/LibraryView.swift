import SwiftUI

/// Library tab: favorites, playlists, history.
struct LibraryView: View {
    @Environment(LibraryViewModel.self) private var library

    var body: some View {
 @Bindable var library = library
 NavigationStack {
     List {
  Section {
      NavigationLink { FavoritesView() } label: {
   sectionLabel(.favorites, color: .pink)
      }
      NavigationLink { HistoryView() } label: {
   sectionLabel(.history, color: .blue)
      }
  }

  Section {
      Button { library.startCreatingPlaylist() } label: {
   HStack(spacing: 12) {
Image(systemName: "plus")
    .font(.title3.weight(.semibold))
    .frame(width: 52, height: 52)
    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.quaternary))
Text("Nouvelle playlist")
   }
      }
      ForEach(library.playlists) { playlist in
   NavigationLink(value: playlist) {
PlaylistRow(playlist: playlist)
   }
   .contextMenu {
Button { library.startRenaming(playlist) } label: {
    Label("Renommer", systemImage: "pencil")
}
Button(role: .destructive) { library.delete(playlist) } label: {
    Label("Supprimer", systemImage: "trash")
}
   }
   .swipeActions {
Button(role: .destructive) { library.delete(playlist) } label: {
    Label("Supprimer", systemImage: "trash")
}
Button { library.startRenaming(playlist) } label: {
    Label("Renommer", systemImage: "pencil")
}
.tint(.gray)
   }
      }
  } header: {
      Text("Playlists")
  }
     }
     .navigationTitle("Bibliothèque")
     .navigationDestination(for: StoredPlaylist.self) { LocalPlaylistView(playlist: $0) }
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
 }
    }

    private func sectionLabel(_ section: LibraryViewModel.Section, color: Color) -> some View {
 HStack(spacing: 12) {
     Image(systemName: section.systemImage)
  .font(.body.weight(.semibold))
  .foregroundStyle(.white)
  .frame(width: 32, height: 32)
  .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(color.gradient))
     Text(section.title)
     Spacer()
     Text("\(library.count(for: section))")
  .foregroundStyle(.secondary)
 }
 .accessibilityElement(children: .combine)
    }
}

struct PlaylistRow: View {
    let playlist: StoredPlaylist
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
 HStack(spacing: 12) {
     PlaylistMosaicView(urls: playlist.artworkURLs, size: 52)
     VStack(alignment: .leading, spacing: 2) {
  Text(playlist.name).lineLimit(1)
  Text("\(playlist.trackCount) titres")
      .font(.subheadline)
      .foregroundStyle(.secondary)
     }
 }
 .padding(.vertical, appearance.listDensity.rowPadding)
 .accessibilityElement(children: .combine)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    LibraryView()
        .environment(environment.appearance)
        .environment(environment.playerViewModel)
 .environment(environment.libraryViewModel)
        .environment(environment.library)
}
