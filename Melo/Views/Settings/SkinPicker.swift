import SwiftUI

/// All the themes, each card drawn with its own colors, shapes and typeface: the original ones,
/// then the signature ones. Below, the custom ones and the automatic change. Several rows when placed in a form.
struct SkinPicker: View {
    /// False at first launch: only the cards.
    var showsOptions = true
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(AppSkin.allCases) { skin in
                let isSelected = appearance.customTheme == nil && appearance.skin == skin
                Button { appearance.apply(skin) } label: {
                    ThemeCard(look: .original(skin), title: skin.title, tagline: skin.tagline,
                              isLight: skin.preferredMode == .light, isSelected: isSelected)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(Text(skin.title))
                .accessibilityHint(Text(skin.tagline))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
            ForEach(SignatureArt.allCases) { art in signatureButton(art) }
        }
        .padding(.vertical, 6)
        if showsOptions {
            NavigationLink { CustomThemesView() } label: {
                LabeledContent {
                    Text(appearance.customTheme?.name ?? "").lineLimit(1)
                } label: {
                    Label("Mes thèmes", systemImage: "paintpalette")
                }
            }
            AutoThemeControls()
        }
    }

    private func signatureButton(_ art: SignatureArt) -> some View {
        let theme = SignatureThemes.theme(art)
        let isSelected = appearance.customTheme?.id == theme.id
        return Button { appearance.apply(theme) } label: {
            ThemeCard(look: ThemeLook(theme), title: art.title, tagline: art.tagline,
                      isLight: theme.mode == .light, isSelected: isSelected)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(Text(art.title))
        .accessibilityHint(Text(art.tagline))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .contextMenu {
            // The copy can be changed in "Mes thèmes".
            Button { appearance.save(theme.duplicated()) } label: {
                Label(V("Copier dans Mes thèmes"), systemImage: "plus.square.on.square")
            }
        }
    }
}

private struct ThemeCard: View {
    let look: ThemeLook
    let title: LocalizedStringResource
    let tagline: LocalizedStringResource
    let isLight: Bool
    let isSelected: Bool

    var body: some View {
        let colors = look.colors
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                ThemeEmblem(look: look, size: 64)
                Spacer(minLength: 0)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(colors.accent)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.headline, design: look.fontDesign).weight(look.headingWeight).width(look.headingWidth))
                    .textCase(look.uppercasesHeadings ? .uppercase : nil)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(tagline)
                    .font(.system(.caption, design: look.fontDesign).width(look.fontWidth))
                    .foregroundStyle(colors.textSecondary)
                    .lineLimit(2, reservesSpace: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(look.panelShape.fill(colors.background))
        .overlay(look.panelShape.strokeBorder(isSelected ? colors.accent : colors.outline,
                                              lineWidth: isSelected ? 3 : look.outlineWidth))
        .environment(\.colorScheme, isLight ? .light : .dark)
    }
}

/// One theme for the day, one for the night. Applied by `LaunchTasks`.
private struct AutoThemeControls: View {
    @AppStorage(AutoTheme.Key.enabled) private var isEnabled = false
    @AppStorage(AutoTheme.Key.daySkin) private var daySkin: AppSkin = .vinyl
    @AppStorage(AutoTheme.Key.nightSkin) private var nightSkin: AppSkin = .arcade
    @AppStorage(AutoTheme.Key.dayStart) private var dayStart = AutoTheme.defaultDayStart
    @AppStorage(AutoTheme.Key.nightStart) private var nightStart = AutoTheme.defaultNightStart

    var body: some View {
        Toggle("Changer selon l'heure", isOn: $isEnabled)
        if isEnabled {
            skinPicker("Thème de jour", $daySkin)
            hourPicker("Début du jour", $dayStart)
            skinPicker("Thème de nuit", $nightSkin)
            hourPicker("Début de la nuit", $nightStart)
        }
    }

    private func skinPicker(_ title: LocalizedStringKey, _ selection: Binding<AppSkin>) -> some View {
        Picker(title, selection: selection) {
            ForEach(AppSkin.allCases) { Text($0.title).tag($0) }
        }
    }

    private func hourPicker(_ title: LocalizedStringKey, _ selection: Binding<Int>) -> some View {
        Picker(title, selection: selection) {
            ForEach(0..<24, id: \.self) { Text("\($0) h").tag($0) }
        }
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    NavigationStack { Form { SkinPicker() } }.meloEnvironment(environment)
}
