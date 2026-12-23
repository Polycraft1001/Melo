import SwiftUI
import UniformTypeIdentifiers

/// "Données" section of the settings: backup, history, hidden recommendations and image cache.
struct DataSettingsSection: View {
    private struct BackupFile: Identifiable {
        let id = UUID()
        let url: URL
    }

    @Environment(LibraryViewModel.self) private var library
    @State private var isConfirmingHistoryClear = false
    @State private var backupFile: BackupFile?
    @State private var isPickingBackup = false
    @State private var message: String?
    private let blocklist = RecommendationBlocklist.shared

    var body: some View {
        Section {
            Button("Créer une sauvegarde") { createBackup() }
                .sheet(item: $backupFile) { ShareSheet(items: [$0.url]).ignoresSafeArea() }
            Button("Restaurer une sauvegarde") { isPickingBackup = true }
                .fileImporter(isPresented: $isPickingBackup, allowedContentTypes: [.json]) { restore($0) }
                .alert("Sauvegarde", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(message ?? "")
                }
            Button("Effacer l'historique d'écoute", role: .destructive) { isConfirmingHistoryClear = true }
                .confirmationDialog("Effacer tout l'historique ?", isPresented: $isConfirmingHistoryClear,
                                    titleVisibility: .visible) {
                    Button("Effacer l'historique", role: .destructive) { library.clearHistory() }
                }
            Button("Réautoriser les recommandations masquées") { blocklist.clear() }
                .disabled(blocklist.isEmpty)
            Button("Vider le cache des images") {
                Task { await ImageLoader.shared.clearAll() }
            }
        } header: {
            Text("Données")
        } footer: {
            Text("La sauvegarde contient tes playlists, favoris, historique et réglages, sans les titres téléchargés. La restauration ajoute ce qui manque et ne supprime rien.")
        }
    }

    private func createBackup() {
        do {
            backupFile = BackupFile(url: try library.library.makeBackup().writeFile())
        } catch {
            message = String(localized: "La sauvegarde a échoué : \(error.localizedDescription)")
        }
    }

    private func restore(_ result: Result<URL, any Error>) {
        do {
            let url = try result.get()
            // Files outside the app are only readable between these two calls.
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
            let backup = try MeloBackup.decode(Data(contentsOf: url))
            let summary = try library.library.restore(backup)
            backup.applySettings(to: .standard)
            message = String(localized: "Ajoutés : \(summary.playlists) playlists, \(summary.favorites) favoris, \(summary.plays) écoutes. Relance Melo pour appliquer les réglages.")
        } catch {
            message = String(localized: "La restauration a échoué : \(error.localizedDescription)")
        }
    }
}
