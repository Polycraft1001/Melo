import SwiftUI

/// "Up next": reorder, swipe to remove (with undo), tap to jump, clear or save as a playlist.
struct QueueView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(LibraryRepository.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingClear = false
    @State private var isNamingPlaylist = false
    @State private var playlistName = ""

    /// How long a removal can be undone.
    private static let undoDelay: Duration = .seconds(6)

    var body: some View {
        NavigationStack {
            List {
                if let track = player.track {
                    Section {
                        TrackRow(track: track).meloRow()
                    } header: {
                        SectionHeader(title: "En lecture").padding(.horizontal, -16)
                    }
                }
                Section {
                    if player.upcoming.isEmpty {
                        Text("Rien d'autre dans la file. Ajoute des titres avec « Lire ensuite » ou « Ajouter à la file ».")
                            .font(.subheadline)
                            .foregroundStyle(Palette.textSecondary)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .meloPanel()
                            .meloRow()
                    }
                    ForEach(player.upcoming) { item in
                        Button { player.jump(to: item) } label: {
                            TrackRow(track: item.track)
                        }
                        .buttonStyle(.plain)
                        .meloRow()
                    }
                    .onMove { player.moveInQueue(from: $0, to: $1) }
                    .onDelete { player.removeFromQueue(at: $0) }
                } header: {
                    HStack(spacing: 8) {
                        SectionHeader(title: "À suivre").padding(.horizontal, -16)
                        if player.isShuffled {
                            Image(systemName: "shuffle")
                                .font(.melo(.caption, weight: .bold))
                                .foregroundStyle(Palette.accent)
                                .accessibilityLabel(Text("Lecture aléatoire activée"))
                        }
                    }
                }
            }
            .meloListStyle()
            .environment(\.editMode, .constant(.active)) // reorder handles always visible
            .safeAreaInset(edge: .bottom) { undoBar }
            .animation(.default, value: player.service.lastRemoval)
            .task(id: player.service.lastRemoval?.id) {
                guard player.service.lastRemoval != nil else { return }
                try? await Task.sleep(for: Self.undoDelay)
                if !Task.isCancelled { player.service.forgetRemoval() }
            }
            .navigationTitle("File d'attente")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Palette.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            playlistName = ""
                            isNamingPlaylist = true
                        } label: {
                            Label("Enregistrer comme playlist", systemImage: "music.note.list")
                        }
                        .disabled(!player.hasTrack)
                        Button(role: .destructive) { isConfirmingClear = true } label: {
                            Label("Vider la file", systemImage: "trash")
                        }
                        .disabled(player.upcoming.isEmpty)
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel(Text("Options de la file"))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
            .confirmationDialog("Vider la file ?", isPresented: $isConfirmingClear, titleVisibility: .visible) {
                Button("Vider la file", role: .destructive) {
                    player.removeFromQueue(at: IndexSet(integersIn: 0..<player.upcoming.count))
                }
            } message: {
                Text("Le titre en cours continue.")
            }
            .alert("Enregistrer comme playlist", isPresented: $isNamingPlaylist) {
                TextField("Nom", text: $playlistName)
                Button("Enregistrer") {
                    // The whole queue: tracks already played, the current one and the next ones.
                    library.createPlaylist(named: playlistName, tracks: player.service.queue.items.map(\.track))
                }
                Button("Annuler", role: .cancel) {}
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder private var undoBar: some View {
        if let removal = player.service.lastRemoval {
            HStack {
                Text(removal.entries.count == 1 ? "Titre retiré" : "\(removal.entries.count) titres retirés")
                    .font(.subheadline)
                Spacer()
                Button("Annuler") { player.service.undoRemoval() }
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Palette.accent)
            }
            .padding(14)
            .meloPanel(fill: Palette.field)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    QueueView()
        .meloEnvironment(environment)
        .onAppear { environment.playerViewModel.play(PreviewData.tracks) }
}
