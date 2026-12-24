import SwiftUI

/// All the themes, each card drawn with its own colors, shapes and typeface,
/// then the custom ones and the automatic change. Several rows when placed in a form.
struct SkinPicker: View {
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(AppSkin.allCases) { skin in
                Button { appearance.apply(skin) } label: { card(skin) }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityLabel(Text(skin.title))
                    .accessibilityHint(Text(skin.tagline))
                    .accessibilityAddTraits(isSelected(skin) ? .isSelected : [])
            }
        }
        .padding(.vertical, 6)
        NavigationLink { CustomThemesView() } label: {
            LabeledContent {
                Text(appearance.customTheme?.name ?? "").lineLimit(1)
            } label: {
                Label("Mes thèmes", systemImage: "paintpalette")
            }
        }
        AutoThemeControls()
    }

    private func isSelected(_ skin: AppSkin) -> Bool {
        appearance.customTheme == nil && appearance.skin == skin
    }

    private func card(_ skin: AppSkin) -> some View {
        let colors = skin.colors
        let isSelected = isSelected(skin)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                ThemeEmblem(skin: skin, size: 64)
                Spacer(minLength: 0)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(colors.accent)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(skin.title)
                    .font(.system(.headline, design: skin.fontDesign).weight(skin.headingWeight).width(skin.headingWidth))
                    .textCase(skin.uppercasesHeadings ? .uppercase : nil)
                    .foregroundStyle(.primary)
                Text(skin.tagline)
                    .font(.system(.caption, design: skin.fontDesign).width(skin.fontWidth))
                    .foregroundStyle(colors.textSecondary)
                    .lineLimit(2, reservesSpace: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(skin.panelShape.fill(colors.background))
        .overlay(skin.panelShape.strokeBorder(isSelected ? colors.accent : colors.outline,
                                              lineWidth: isSelected ? 3 : skin.outlineWidth))
        .environment(\.colorScheme, skin.preferredMode == .light ? .light : .dark)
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
