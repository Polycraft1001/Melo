import SwiftUI

/// Themes shared on GitHub, to add in one tap.
struct ThemeGalleryView: View {
    @Environment(AppearanceSettings.self) private var appearance
    @State private var items: [ThemeGallery.Item]?
    @State private var errorMessage: String?
    @State private var attempt = 0

    var body: some View {
        ScrollView {
            if let errorMessage {
                StateView(kind: .error(errorMessage, retry: { attempt += 1 }))
            } else if let items {
                LazyVStack(spacing: 14) {
                    ForEach(items) { card($0) }
                    Text(L("Tu as créé un beau thème ? Partage son fichier et propose-le sur la page GitHub de Melo."))
                        .font(.footnote).foregroundStyle(Palette.textSecondary).multilineTextAlignment(.center)
                    Link(L("Proposer un thème"), destination: URL(string: "https://github.com/Polycraft1001/Melo/tree/main/themes")!)
                        .font(.footnote.weight(.semibold))
                }
                .padding(16)
            } else {
                ProgressView().padding(40)
            }
        }
        .frame(maxWidth: .infinity)
        .background { ThemeBackground() }
        .navigationTitle(L("Galerie de thèmes"))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: attempt) {
            guard items == nil else { return }
            errorMessage = nil
            do {
                items = try await ThemeGallery().load()
            } catch {
                if !Task.isCancelled { errorMessage = MusicSourceError.from(error).errorDescription ?? "" }
            }
        }
    }

    /// The identifier changes at each download: a theme is recognised by its content.
    private func installed(_ theme: CustomTheme) -> CustomTheme? {
        appearance.customThemes.first { $0.name == theme.name && $0.colors == theme.colors }
    }

    private func card(_ item: ThemeGallery.Item) -> some View {
        let look = ThemeLook(item.theme)
        let existing = installed(item.theme)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                ThemeEmblem(look: look, size: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: item.theme.name).font(.headline)
                    Text(L("Par \(item.author)")).font(.caption).foregroundStyle(look.colors.textSecondary)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                swatch(look.colors.accent)
                swatch(look.colors.fill)
                swatch(look.colors.second)
                swatch(look.colors.elevated)
                Spacer(minLength: 0)
                if existing == nil {
                    button(L("Ajouter"), look) { appearance.save(item.theme) }
                } else {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(look.colors.accent)
                        .accessibilityLabel(Text(L("Déjà ajouté")))
                }
                button(L("Utiliser"), look) { appearance.apply(existing ?? item.theme) }
            }
        }
        .padding(16)
        .background(look.colors.background, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(look.colors.outline, lineWidth: 1))
    }

    private func swatch(_ color: Color) -> some View {
        Circle().fill(color).frame(width: 22, height: 22).accessibilityHidden(true)
    }

    private func button(_ title: String, _ look: ThemeLook, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(look.colors.onFill)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(look.colors.fill, in: Capsule())
        }
        .buttonStyle(PressableButtonStyle())
    }
}

#Preview {
    NavigationStack { ThemeGalleryView() }.meloEnvironment(AppEnvironment.preview())
}
