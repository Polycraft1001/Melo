import SwiftUI

/// "Données" section of the settings: history and image cache.
struct DataSettingsSection: View {
    @Environment(LibraryViewModel.self) private var library
    @State private var isConfirmingHistoryClear = false

    var body: some View {
        Section("Données") {
            Button("Effacer l'historique d'écoute", role: .destructive) { isConfirmingHistoryClear = true }
                .confirmationDialog("Effacer tout l'historique ?", isPresented: $isConfirmingHistoryClear,
                                    titleVisibility: .visible) {
                    Button("Effacer l'historique", role: .destructive) { library.clearHistory() }
                }
            Button("Vider le cache des images") {
                Task { await ImageLoader.shared.clearAll() }
            }
        }
    }
}
