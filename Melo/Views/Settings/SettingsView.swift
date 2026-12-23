import SwiftUI

/// Settings: appearance customization, playback, offline, data, about.
struct SettingsView: View {
    @Environment(AppearanceSettings.self) private var appearance
    @Environment(PlaybackSettings.self) private var playback
    @State private var isConfirmingReset = false

    var body: some View {
        @Bindable var appearance = appearance
        @Bindable var playback = playback
        NavigationStack {
            Form {
                Group {
                    Section {
                        AppearancePreview()
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }

                    Section("Thème") { SkinPicker() }

                    AppIconSection()

                    Section {
                        LabeledContent("Partage avec les widgets") {
                            Text(AppGroup.isAvailable ? "Actif" : "Non autorisé")
                        }
                    } footer: {
                        if !AppGroup.isAvailable {
                            Text("L'installation n'a pas accordé le groupe d'app : les widgets restent vides. Réinstalle Melo avec SideStore.")
                        }
                    }

                    Section("Couleurs") {
                        Picker("Mode", selection: $appearance.theme) {
                            ForEach(AppTheme.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .listRowSeparator(.hidden)
                        AccentPicker(selection: $appearance.accent)
                    }

                    Section {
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
                    } header: {
                        Text("Interface")
                    }

                    Section {
                        Toggle("Normaliser le volume", isOn: $playback.normalizeVolume)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Fondu entre les titres")
                                Spacer()
                                Text(playback.fadeDuration == 0 ? String(localized: "Désactivé") : String(localized: "\(Int(playback.fadeDuration)) s"))
                                    .font(.melo(.caption)).foregroundStyle(.secondary)
                            }
                            Slider(value: $playback.fadeDuration, in: PlaybackSettings.fadeRange, step: 1)
                        }
                    } header: {
                        Text("Lecture")
                    } footer: {
                        Text("La normalisation baisse les titres plus forts que la référence de YouTube (-14 LUFS). Le fondu baisse le son à la fin d'un titre et le remonte au début du suivant.")
                    }

                    DownloadSettingsSection()

                    Section("Interaction") {
                        Toggle("Retours haptiques", isOn: $appearance.hapticsEnabled)
                    }

                    Section("Données d'écoute") {
                        Button("Oublier les correspondances d'import") { Task { await MatchCache.shared.clear() } }
                    }

                    DataSettingsSection()

                    Section {
                        NavigationLink { AboutView() } label: {
                            Label("À propos de Melo", systemImage: "info.circle")
                        }
                        Button("Réinitialiser l'apparence") { isConfirmingReset = true }
                    }
                }
                .listRowBackground(Palette.surface)
            }
            .scrollContentBackground(.hidden)
            .background { ThemeBackground() }
            .navigationTitle("Réglages")
            .confirmationDialog("Réinitialiser l'apparence ?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                Button("Réinitialiser", role: .destructive) {
                    withAnimation { appearance.reset() }
                }
            }
            .animation(.default, value: appearance.accent)
        }
    }
}

/// Grid of accent swatches.
private struct AccentPicker: View {
    @Binding var selection: AccentChoice
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Couleur d'accent")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 12)], spacing: 12) {
                ForEach(AccentChoice.allCases) { choice in
                    Button { selection = choice } label: {
                        swatch(choice)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(choice.title))
                    .accessibilityAddTraits(selection == choice ? .isSelected : [])
                }
            }
            Text(selection == .artwork
                 ? "La couleur s'adapte à la pochette du titre en cours."
                 : "Couleur fixe dans toute l'app.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private func swatch(_ choice: AccentChoice) -> some View {
        ZStack {
            if let color = choice.color {
                Circle().fill(color)
            } else {
                Circle().fill(AngularGradient(colors: [.pink, .orange, .yellow, .green, .blue, .purple, .pink],
                                              center: .center))
                Image(systemName: "photo")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
            }
            if selection == choice {
                Circle().strokeBorder(.primary, lineWidth: 2).padding(-4)
            }
        }
        .frame(width: 36, height: 36)
        .frame(width: 44, height: 44)
    }
}

/// Live preview of the current appearance choices.
private struct AppearancePreview: View {
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
        let track = PreviewData.track
        HStack(spacing: 14) {
            ArtworkView(url: track.artworkURL, size: 64)
            VStack(alignment: .leading, spacing: 4) {
                Text(track.title).font(.headline)
                Text(track.artistName).font(.subheadline).foregroundStyle(.secondary)
                Capsule().fill(.tint).frame(width: 120, height: 4)
            }
            Spacer()
            Image(systemName: "play.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.tint)
        }
        .padding()
        .meloPanel(fill: Palette.field)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Aperçu de l'apparence"))
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    SettingsView()
        .meloEnvironment(environment)
        .tint(environment.appearance.resolvedAccent)
}
