import SwiftUI
import UIKit

/// App icons: the original melon and one per theme (drawn by `scripts/make-icon.py`).
enum AppIconChoice: String, CaseIterable, Identifiable {
    case melon, vinyl, poster, arcade, aurora, hardtekk, whitegirl, disco, lofi

    static let followsThemeKey = "appearance.iconFollowsTheme"

    var id: String { rawValue }

    init(skin: AppSkin) {
 switch skin {
        case .vinyl: self = .vinyl
        case .poster: self = .poster
        case .arcade: self = .arcade
        case .aurora: self = .aurora
        case .hardtekk: self = .hardtekk
        case .whitegirl: self = .whitegirl
        case .disco: self = .disco
        case .lofi: self = .lofi
        }
    }

    /// Name in the asset catalog; `nil` is the main icon.
    var iconName: String? { self == .melon ? nil : "AppIcon\(rawValue.capitalized)" }
    var previewName: String { "IconPreview\(rawValue.capitalized)" }

    var title: LocalizedStringResource {
        switch self {
 case .melon: "Melon"
        case .vinyl: "Vinyle"
        case .poster: "Affiche"
        case .arcade: "Arcade"
 case .aurora: "Aurore"
        case .hardtekk: "Hardtekk"
        case .whitegirl: "White Girl Music"
        case .disco: "Disco"
        case .lofi: "Lo-fi"
 }
    }

    @MainActor static var current: AppIconChoice {
        let name = UIApplication.shared.alternateIconName
        return allCases.first { $0.iconName == name } ?? .melon
    }

    /// iOS shows its own confirmation message. Returns `false` if the change failed.
    @MainActor func apply() async -> Bool {
 guard UIApplication.shared.supportsAlternateIcons else { return false }
        guard Self.current != self else { return true }
        do {
     try await UIApplication.shared.setAlternateIconName(iconName)
     return true
 } catch {
     return false
        }
    }
}

/// Settings section: icon choice, or the icon of the current theme.
struct AppIconSection: View {
    @Environment(AppearanceSettings.self) private var appearance
    @AppStorage(AppIconChoice.followsThemeKey) private var followsTheme = true
    @State private var selected = AppIconChoice.melon
    @State private var hasFailed = false

    var body: some View {
 Section {
     Toggle("Suivre le thème", isOn: $followsTheme)
     ScrollView(.horizontal, showsIndicators: false) {
         HStack(spacing: 14) {
      ForEach(AppIconChoice.allCases) { choice in
          Button {
       followsTheme = false
       select(choice)
   } label: { tile(choice) }
   .buttonStyle(.plain)
   .accessibilityLabel(Text(choice.title))
   .accessibilityAddTraits(selected == choice ? .isSelected : [])
      }
  }
         .padding(.vertical, 6)
         .padding(.horizontal, 3)
            }
        } header: {
     Text("Icône de l'app")
        } footer: {
     if hasFailed { Text("iOS a refusé le changement d'icône. Réessaie dans un instant.") }
        }
 .onAppear { selected = .current }
 .onChange(of: followsTheme) { _, follows in
     if follows { select(AppIconChoice(skin: appearance.skin)) }
 }
        .onChange(of: appearance.skin) { _, skin in
            if followsTheme { select(AppIconChoice(skin: skin)) }
        }
    }

    private func select(_ choice: AppIconChoice) {
 Task {
     hasFailed = !(await choice.apply())
     selected = .current
 }
    }

    private func tile(_ choice: AppIconChoice) -> some View {
 VStack(spacing: 6) {
            Image(choice.previewName)
  .resizable()
  .frame(width: 60, height: 60)
  .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
  .overlay {
      RoundedRectangle(cornerRadius: 14, style: .continuous)
   .strokeBorder(selected == choice ? Palette.accent : .primary.opacity(0.15),
   lineWidth: selected == choice ? 3 : 1)
         }
     Text(choice.title).font(.melo(.caption)).foregroundStyle(selected == choice ? .primary : .secondary)
        }
    }
}
