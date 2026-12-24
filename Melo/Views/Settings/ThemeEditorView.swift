import SwiftUI

/// Editor of a custom theme. The draft is shown live in the app, and only kept with "Enregistrer".
/// The presenter calls `endPreview()` once the sheet is closed.
struct ThemeEditorView: View {
    private enum Page: String, CaseIterable, Identifiable {
        case colors, shapes, type, player

        var id: String { rawValue }

        var title: LocalizedStringResource {
            switch self {
            case .colors: "Couleurs"
            case .shapes: "Formes"
            case .type: "Texte"
            case .player: "Décor"
            }
        }
    }

    @Environment(AppearanceSettings.self) private var appearance
    @Environment(\.dismiss) private var dismiss

    @State private var draft: CustomTheme
    @State private var page = Page.colors
    @State private var editsDark: Bool
    @State private var seed: Color
    @State private var isConfirmingCancel = false
    private let original: CustomTheme
    private let onSave: (CustomTheme) -> Void

    init(theme: CustomTheme, onSave: @escaping (CustomTheme) -> Void) {
        original = theme
        self.onSave = onSave
        _draft = State(initialValue: theme)
        _editsDark = State(initialValue: theme.mode != .light)
        _seed = State(initialValue: Color(hex: theme.colors.fill.dark))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ThemePreviewPanel()
                    .environment(\.colorScheme, editsDark ? .dark : .light)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                Picker("Partie du thème", selection: $page) {
                    ForEach(Page.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                Form { sections }
            }
            .navigationTitle("Éditeur de thème")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        if draft == original { dismiss() } else { isConfirmingCancel = true }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        onSave(draft.sanitized())
                        dismiss()
                    }
                }
            }
            .confirmationDialog("Abandonner les modifications ?", isPresented: $isConfirmingCancel,
                                titleVisibility: .visible) {
                Button("Abandonner", role: .destructive) { dismiss() }
            }
        }
        .interactiveDismissDisabled(draft != original)
        .onChange(of: draft, initial: true) { _, draft in appearance.preview(draft) }
    }

    @ViewBuilder private var sections: some View {
        switch page {
        case .colors: colorSections
        case .shapes: shapeSections
        case .type: typeSections
        case .player: drawingSections
        }
    }

    // MARK: - Colors

    @ViewBuilder private var colorSections: some View {
        Section("Thème") {
            TextField("Nom", text: $draft.name)
            Picker("Mode à l'activation", selection: $draft.mode) {
                ForEach(AppTheme.allCases) { Text($0.title).tag($0) }
            }
        }
        Section {
            ColorPicker("Couleur de départ", selection: $seed, supportsOpacity: false)
            Button("Créer toute la palette") {
                draft.colors = .generated(from: UIColor(seed).hexValue)
            }
        } footer: {
            Text("Remplace toutes les couleurs, en clair et en sombre.")
        }
        Section {
            Picker("Version modifiée", selection: $editsDark) {
                Text("Clair").tag(false)
                Text("Sombre").tag(true)
            }
            .pickerStyle(.segmented)
            ForEach(ThemeColorRole.allCases) { role in
                ColorPicker(selection: color(role), supportsOpacity: false) { Text(role.title) }
            }
        } header: {
            Text("Détail des couleurs")
        }
        if !draft.colors.isReadable {
            Section {
                Label("Certains textes seront difficiles à lire.", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Button("Corriger les contrastes") { draft.colors = draft.colors.madeReadable() }
            }
        }
    }

    private func color(_ role: ThemeColorRole) -> Binding<Color> {
        let mode: WritableKeyPath<CustomTheme.HexPair, UInt32> = editsDark ? \.dark : \.light
        let path = role.keyPath.appending(path: mode)
        return Binding(
            get: { Color(hex: draft.colors[keyPath: path]) },
            set: { draft.colors[keyPath: path] = UIColor($0).hexValue })
    }

    // MARK: - Shapes

    @ViewBuilder private var shapeSections: some View {
        Section("Coins") {
            option("Style", $draft.corner)
            slider("Panneaux", $draft.panelRadius, 0...40, step: 1)
            slider("Tuiles", $draft.tileRadius, 0...40, step: 1)
            slider("Boutons et puces", $draft.controlRadius, 0...40, step: 1)
            slider("Bouton lecture", $draft.playRadius, 0...40, step: 1)
            percentSlider("Pochettes", $draft.artworkRatio, 0...0.5)
        }
        Section("Contours et ombres") {
            slider("Épaisseur", $draft.outlineWidth, 0...5, step: 0.5)
            percentSlider("Opacité des contours", $draft.outlineOpacity, 0...1)
            Toggle("Contour des boutons", isOn: $draft.outlinesControls)
            Toggle("Ombre pleine décalée", isOn: $draft.hasHardShadow)
        }
        Section("Transparence") {
            percentSlider("Opacité des panneaux", $draft.panelOpacity, 0.2...1)
        }
    }

    // MARK: - Type

    @ViewBuilder private var typeSections: some View {
        Section("Police") {
            option("Famille", $draft.typeface)
            option("Largeur du texte", $draft.textWidth)
        }
        // Not "Titres" alone: that key means songs in the translations.
        Section("Titres de l'interface") {
            option("Largeur des titres", $draft.headingWidth)
            option("Graisse", $draft.headingWeight)
            Toggle("En majuscules", isOn: $draft.uppercasesHeadings)
        }
    }

    // MARK: - Drawings

    @ViewBuilder private var drawingSections: some View {
        Section("Fond") {
            option("Motif", $draft.backdrop)
            if draft.backdrop == .marble {
                TextField("Mot affiché", text: $draft.backdropWord)
                    .textInputAutocapitalization(.characters)
            }
            if draft.backdrop != .plain {
                percentSlider("Intensité", $draft.backdropStrength, 0...1)
            }
        }
        Section("Grand lecteur") {
            option("Scène", $draft.stage)
            percentSlider("Taille de la scène", $draft.stageScale, 0.6...1)
            option("Barre de lecture", $draft.scrubber)
        }
        Section {
            option("Repère du titre en cours", $draft.mark)
            Picker("Emblème et icône", selection: $draft.base) {
                ForEach(AppSkin.allCases) { Text($0.title).tag($0) }
            }
        } header: {
            Text("Détails")
        } footer: {
            Text("L'emblème choisit aussi l'icône de l'app et le style des widgets, qui prennent tes couleurs.")
        }
    }

    // MARK: - Rows

    private func option<Option: ThemeOption>(_ title: LocalizedStringKey, _ selection: Binding<Option>) -> some View {
        Picker(title, selection: selection) {
            ForEach(Array(Option.allCases)) { Text($0.title).tag($0) }
        }
    }

    private func slider(_ title: LocalizedStringKey, _ value: Binding<Double>, _ range: ClosedRange<Double>,
                        step: Double) -> some View {
        row(title, value: value.wrappedValue.formatted(.number.precision(.fractionLength(0...1)))) {
            Slider(value: value, in: range, step: step) { Text(title) }
        }
    }

    private func percentSlider(_ title: LocalizedStringKey, _ value: Binding<Double>,
                               _ range: ClosedRange<Double>) -> some View {
        row(title, value: value.wrappedValue.formatted(.percent.precision(.fractionLength(0)))) {
            Slider(value: value, in: range, step: 0.01) { Text(title) }
        }
    }

    private func row(_ title: LocalizedStringKey, value: String, @ViewBuilder control: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(value).font(.caption).monospacedDigit().foregroundStyle(.secondary)
            }
            .accessibilityHidden(true)
            control()
        }
    }
}

/// Real components of the app, drawn with the theme being edited.
private struct ThemePreviewPanel: View {
    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 14) {
                PlayerStage(size: 124)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Titre du morceau").meloHeading(.title3).lineLimit(1)
                    Text("Artiste").font(.melo(.subheadline)).foregroundStyle(Palette.textSecondary)
                    HStack(spacing: 10) {
                        BigPlayButton(isPlaying: false, size: 44) {}
                        Chip(text: Text("Pop"), isSelected: true) {}
                        Chip(text: Text("Rock"), isSelected: false) {}
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ThemeScrubber(sampleProgress: 0.42)
            HStack(spacing: 10) {
                SelectionBar(isOn: true)
                Text("Titre en cours").font(.body.weight(.medium)).foregroundStyle(Palette.accent)
                Spacer()
                Text("3:24").font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
            }
            .padding(10)
            .meloPanel()
        }
        .foregroundStyle(.primary)
        .tint(Palette.accent)
        .padding(14)
        .background { ThemeBackground() }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.gray.opacity(0.35), lineWidth: 1))
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Aperçu du thème"))
    }
}

#Preview {
    ThemeEditorView(theme: CustomTheme(copying: .aurora)) { _ in }
        .meloEnvironment(AppEnvironment.preview())
}
