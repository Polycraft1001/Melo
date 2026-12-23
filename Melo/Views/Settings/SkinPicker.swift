import SwiftUI

/// All the themes, each card drawn with its own colors, shapes and typeface.
struct SkinPicker: View {
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
     ForEach(AppSkin.allCases) { skin in
  Button { appearance.apply(skin) } label: { card(skin) }
      .buttonStyle(PressableButtonStyle())
      .accessibilityLabel(Text(skin.title))
      .accessibilityHint(Text(skin.tagline))
      .accessibilityAddTraits(appearance.skin == skin ? .isSelected : [])
     }
        }
        .padding(.vertical, 6)
    }

    private func card(_ skin: AppSkin) -> some View {
 let colors = skin.colors
        let isSelected = appearance.skin == skin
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

#Preview {
    let environment = AppEnvironment.preview()
    SkinPicker().padding().meloEnvironment(environment)
}
