import SwiftUI

struct FavoritesView: View {
    @Environment(LibraryViewModel.self) private var library
    @Environment(PlayerViewModel.self) private var player
    @Environment(OfflineStore.self) private var offline
    @Environment(AppEnvironment.self) private var environment
    @State private var onlyDownloaded = false
    @State private var isSelecting = false

    var body: some View {
        @Bindable var library = library
        let tracks = library.favorites.filter { !onlyDownloaded || offline.state(of: $0.id) == .downloaded }
        Group {
            if library.library.favorites.isEmpty {
                StateView(kind: .empty(symbol: "heart", title: "Aucun favori",
                                       message: "Appuie sur le cœur dans le lecteur pour retrouver tes titres ici."))
            } else {
                List {
                    PlayAllButtons(tracks: tracks).meloRow(top: 12, bottom: 12)
                    if tracks.isEmpty, onlyDownloaded {
                        Text("Aucun titre téléchargé à afficher.")
                            .font(.footnote)
                            .foregroundStyle(Palette.textSecondary)
                            .meloRow()
                    }
                    ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                        Button { player.play(tracks, startAt: index) } label: {
                            TrackRow(track: track)
                        }
                        .buttonStyle(.plain)
                        .trackActions(track, removal: ("Retirer des favoris", {
                            library.library.setFavorite(track, false)
                        }))
                        .meloRow()
                    }
                }
                .meloListStyle()
                .searchable(text: $library.favoritesFilter, prompt: Text("Filtrer les favoris"))
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Button { isSelecting = true } label: {
                                Label("Sélectionner", systemImage: "checkmark.circle")
                            }
                            .disabled(tracks.isEmpty)
                            Toggle(isOn: $onlyDownloaded) {
                                Label("Téléchargés seulement", systemImage: "line.3.horizontal.decrease.circle")
                            }
                            Divider()
                            DownloadListButtons(tracks: library.library.favorites.map(\.track), offline: offline)
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .accessibilityLabel(Text("Options des favoris"))
                    }
                }
                .sheet(isPresented: $isSelecting) {
                    TrackSelectionSheet(tracks: tracks, removalLabel: "Retirer des favoris") { positions in
                        positions.map { tracks[$0] }.forEach { library.library.setFavorite($0, false) }
                    }
                    .meloEnvironment(environment)
                }
            }
        }
        .background { ThemeBackground() }
        .navigationTitle("Favoris")
    }
}

/// "Play" / "Shuffle" pair at the top of a track list.
struct PlayAllButtons: View {
    let tracks: [Track]
    @Environment(PlayerViewModel.self) private var player

    var body: some View {
        HStack(spacing: 12) {
            Button { player.play(tracks) } label: {
                Label("Lecture", systemImage: "play.fill").frame(maxWidth: .infinity)
            }
            Button { player.shufflePlay(tracks) } label: {
                Label("Aléatoire", systemImage: "shuffle").frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(MeloButtonStyle())
        .disabled(tracks.isEmpty)
        .listRowSeparator(.hidden)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    NavigationStack { FavoritesView() }.meloEnvironment(environment)
}
