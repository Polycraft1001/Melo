import SwiftUI

/// Settings most people never need: details of the interface, widgets, import cache, reset.
struct AdvancedSettingsView: View {
    @Environment(AppearanceSettings.self) private var appearance
    @AppStorage(MovingBackdropSetting.key) private var hasMovingBackdrops = true
    @State private var isConfirmingReset = false

    var body: some View {
        @Bindable var appearance = appearance
        Form {
            Group {
                Section("Interface") {
                    Picker("Fond du lecteur", selection: $appearance.playerBackground) {
                        ForEach(PlayerBackgroundStyle.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Mini-lecteur", selection: $appearance.miniPlayerStyle) {
                        ForEach(MiniPlayerStyle.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Pochettes", selection: $appearance.artworkCorners) {
                        ForEach(ArtworkCornerStyle.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Densité des listes", selection: $appearance.listDensity) {
                        ForEach(ListDensity.allCases) { Text($0.title).tag($0) }
                    }
                    Toggle(V("Fonds animés"), isOn: $hasMovingBackdrops)
                    Toggle("Retours haptiques", isOn: $appearance.hapticsEnabled)
                }

                WidgetSharingSection()

                Section("Données d'écoute") {
                    Button("Oublier les correspondances d'import") { Task { await MatchCache.shared.clear() } }
                }

                Section {
                    Button("Réinitialiser l'apparence") { isConfirmingReset = true }
                }
            }
            .listRowBackground(Palette.surface)
        }
        .scrollContentBackground(.hidden)
        .background { ThemeBackground() }
        .navigationTitle(guideText("Avancé"))
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Réinitialiser l'apparence ?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
            Button("Réinitialiser", role: .destructive) {
                withAnimation { appearance.reset() }
                hasMovingBackdrops = true
            }
        }
    }
}

/// State of the app group. Also shown on the main page when the widgets cannot work.
struct WidgetSharingSection: View {
    var body: some View {
        Section {
            LabeledContent("Partage avec les widgets") {
                Text(AppGroup.isAvailable ? "Actif" : "Non autorisé")
            }
        } footer: {
            if !AppGroup.isAvailable {
                Text("L'installation n'a pas accordé le groupe d'app : les widgets restent vides. Réinstalle Melo avec SideStore.")
            }
        }
    }
}

#Preview {
    NavigationStack { AdvancedSettingsView() }
        .meloEnvironment(AppEnvironment.preview())
}
