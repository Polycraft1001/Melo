import SwiftUI
import UniformTypeIdentifiers

/// Audio files imported from the Files app.
struct LocalFilesView: View {
    @Environment(PlayerViewModel.self) private var player
    @State private var isPicking = false
    @State private var message: String?
    private let store = LocalMusicStore.shared

    var body: some View {
        List {
            Button { isPicking = true } label: {
                Label(store.isImporting ? "Import en cours…" : "Ajouter des fichiers", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(MeloButtonStyle())
            .disabled(store.isImporting)
            .meloRow(top: 12, bottom: 12, trailing: 16)
            if store.tracks.isEmpty {
                Text("Ajoute des fichiers MP3, M4A ou FLAC depuis l'app Fichiers. Melo en garde une copie.")
                    .font(.footnote)
                    .foregroundStyle(Palette.textSecondary)
                    .meloRow()
            }
            ForEach(Array(store.tracks.enumerated()), id: \.element.id) { index, track in
                Button { player.play(store.tracks, startAt: index) } label: { TrackRow(track: track) }
                    .buttonStyle(.plain)
                    .trackActions(track, removal: ("Supprimer le fichier", { store.remove(track) }))
                    .meloRow()
            }
        }
        .meloListStyle()
        .navigationTitle("Fichiers locaux")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls):
                Task {
                    let failures = await store.importFiles(urls)
                    if failures > 0 { message = String(localized: "Fichiers illisibles : \(failures).") }
                }
            case .failure(let error):
                message = error.localizedDescription
            }
        }
        .alert("Fichiers locaux", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message ?? "")
        }
    }
}
