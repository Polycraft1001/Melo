import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// "Mes thèmes": create, edit, share and import custom themes.
struct CustomThemesView: View {
    private enum Sheet: Identifiable {
        case editor(CustomTheme)
        case code(CustomTheme)
        case file(URL)

        var id: String {
            switch self {
            case .editor(let theme): "editor-\(theme.id)"
            case .code(let theme): "code-\(theme.id)"
            case .file(let url): "file-\(url.path)"
            }
        }
    }

    @Environment(AppearanceSettings.self) private var appearance
    @Environment(AppEnvironment.self) private var environment
    @State private var sheet: Sheet?
    /// Applied once the editor is closed: changing the theme rebuilds the tabs under it.
    @State private var saved: CustomTheme?
    @State private var deleted: CustomTheme?
    @State private var isPickingFile = false
    @State private var isPickingPhoto = false
    @State private var photo: PhotosPickerItem?
    @State private var message: String?

    var body: some View {
        Form {
            Group {
                Section {
                    Menu {
                        ForEach(AppSkin.allCases) { skin in
                            Button { sheet = .editor(CustomTheme(copying: skin)) } label: { Text(skin.title) }
                        }
                    } label: {
                        Label("Créer un thème", systemImage: "plus.circle.fill")
                    }
                } footer: {
                    Text("Choisis un thème de départ : Melo en fait une copie. Les 8 thèmes d'origine ne changent jamais.")
                }

                Section {
                    NavigationLink { ThemeGalleryView() } label: {
                        Label(L("Galerie de thèmes"), systemImage: "paintpalette")
                    }
                }

                if !appearance.customThemes.isEmpty {
                    Section("Mes thèmes") {
                        ForEach(appearance.customThemes) { row($0) }
                    }
                }

                Section {
                    Button { isPickingFile = true } label: { Label("Importer un fichier", systemImage: "doc") }
                    Button { isPickingPhoto = true } label: {
                        Label("Importer une image de QR code", systemImage: "qrcode")
                    }
                } footer: {
                    Text("Tu peux aussi scanner le QR code avec l'app Appareil photo.")
                }
            }
            .listRowBackground(Palette.surface)
        }
        .scrollContentBackground(.hidden)
        .background { ThemeBackground() }
        .navigationTitle("Mes thèmes")
        .sheet(item: $sheet, onDismiss: finishEditing) { sheet in
            switch sheet {
            case .editor(let theme):
                ThemeEditorView(theme: theme) { saved = $0 }.meloEnvironment(environment)
            case .code(let theme):
                ThemeCodeView(theme: theme).meloEnvironment(environment)
            case .file(let url):
                ShareSheet(items: [url]).ignoresSafeArea()
            }
        }
        .fileImporter(isPresented: $isPickingFile, allowedContentTypes: [.json]) { importFile($0) }
        .photosPicker(isPresented: $isPickingPhoto, selection: $photo, matching: .images)
        .onChange(of: photo) { _, item in
            guard let item else { return }
            photo = nil
            Task { await importPhoto(item) }
        }
        .confirmationDialog("Supprimer ce thème ?",
                            isPresented: Binding(get: { deleted != nil }, set: { if !$0 { deleted = nil } }),
                            titleVisibility: .visible, presenting: deleted) { theme in
            Button("Supprimer", role: .destructive) { appearance.delete(theme) }
        } message: { theme in
            Text(theme.name)
        }
        .alert("Thèmes", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message ?? "")
        }
    }

    private func row(_ theme: CustomTheme) -> some View {
        let isSelected = appearance.customTheme?.id == theme.id
        return HStack(spacing: 12) {
            Button { appearance.apply(theme) } label: {
                HStack(spacing: 12) {
                    ThemeEmblem(look: ThemeLook(theme), size: 44)
                    Text(theme.name).foregroundStyle(.primary).lineLimit(2)
                    Spacer(minLength: 0)
                    if isSelected { Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accent) }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            Menu { actions(theme) } label: {
                Image(systemName: "ellipsis").frame(width: 40, height: 44).contentShape(Rectangle())
            }
            .accessibilityLabel(Text("Plus d'options"))
        }
    }

    @ViewBuilder private func actions(_ theme: CustomTheme) -> some View {
        Button { sheet = .editor(theme) } label: { Label("Modifier", systemImage: "paintbrush") }
        Button { appearance.save(theme.duplicated()) } label: { Label("Dupliquer", systemImage: "plus.square.on.square") }
        Button { sheet = .code(theme) } label: { Label("Partager par QR code", systemImage: "qrcode") }
        Button { shareFile(theme) } label: { Label("Partager un fichier", systemImage: "square.and.arrow.up") }
        Divider()
        Button(role: .destructive) { deleted = theme } label: { Label("Supprimer", systemImage: "trash") }
    }

    // MARK: - Actions

    private func finishEditing() {
        appearance.endPreview()
        guard let theme = saved else { return }
        saved = nil
        appearance.apply(theme)
    }

    private func shareFile(_ theme: CustomTheme) {
        do {
            sheet = .file(try ThemeSharing.writeFile(for: theme))
        } catch {
            message = error.localizedDescription
        }
    }

    private func importFile(_ result: Result<URL, any Error>) {
        do {
            let url = try result.get()
            // Files outside the app are only readable between these two calls.
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
            add(try ThemeSharing.theme(from: Data(contentsOf: url)))
        } catch {
            message = error.localizedDescription
        }
    }

    private func importPhoto(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                throw ThemeSharing.SharingError.noCode
            }
            add(try ThemeSharing.theme(inImage: data))
        } catch {
            message = error.localizedDescription
        }
    }

    private func add(_ theme: CustomTheme) {
        appearance.save(theme)
        message = String(localized: "« \(theme.name) » a été ajouté à tes thèmes.")
    }
}

/// QR code of a theme, to scan with the Camera app of another iPhone.
private struct ThemeCodeView: View {
    let theme: CustomTheme

    @Environment(\.dismiss) private var dismiss
    @State private var code: UIImage?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let code {
                    Image(uiImage: code)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityLabel(Text("QR code du thème \(theme.name)"))
                    ShareLink(item: Image(uiImage: code),
                              preview: SharePreview(theme.name, image: Image(uiImage: code))) {
                        Label("Partager l'image", systemImage: "square.and.arrow.up")
                    }
                }
                Text("Scanne ce code avec l'app Appareil photo d'un iPhone où Melo est installé.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Spacer(minLength: 0)
            }
            .padding(24)
            .navigationTitle(Text(verbatim: theme.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Fermer") { dismiss() } }
            }
        }
        .onAppear { code = ThemeSharing.qrCode(for: theme) }
    }
}

#Preview {
    NavigationStack { CustomThemesView() }.meloEnvironment(AppEnvironment.preview())
}
