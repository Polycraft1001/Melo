import SwiftUI

/// Pressable style with a subtle scale, used by artwork cards and player controls.
struct PressableButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.96

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
     .scaleEffect(configuration.isPressed ? scale : 1)
     .opacity(configuration.isPressed ? 0.8 : 1)
     .animation(.spring(response: 0.22, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

/// Section header: `// TITLE` in uppercase monospace, with a thin red rule.
struct SectionHeader: View {
    let title: LocalizedStringKey
    var action: (label: LocalizedStringKey, perform: () -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
     Text("//").font(.mono(.subheadline, weight: .bold)).foregroundStyle(Palette.accent)
     Text(title)
  .meloHeading(.subheadline)
  .accessibilityAddTraits(.isHeader)
     Rectangle().fill(Palette.borderSoft).frame(height: 1).alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] }
     if let action {
  Button(action: action.perform) {
      Text(action.label).font(.mono(.caption, weight: .semibold)).textCase(.uppercase)
  }
  .foregroundStyle(Palette.accent)
     }
 }
        .padding(.horizontal, 16)
    }
}

/// Square artwork card with 2 lines, for horizontal shelves.
struct ArtworkCard: View {
    let title: String
    let subtitle: String
    let artworkURL: URL?
    var mosaic: [URL]?
    var size: CGFloat = 148
    var circular = false

    var body: some View {
        VStack(alignment: circular ? .center : .leading, spacing: 8) {
     Group {
  if let mosaic {
      PlaylistMosaicView(urls: mosaic, size: size)
  } else {
      ArtworkView(url: artworkURL, size: size, cornerStyle: circular ? .circle : .square)
  }
     }
     .overlay(Rectangle().strokeBorder(circular ? .clear : Palette.borderSoft, lineWidth: 1))
     VStack(alignment: circular ? .center : .leading, spacing: 2) {
  Text(title)
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(.primary)
  Text(subtitle)
      .font(.mono(.caption2))
      .foregroundStyle(Palette.textSecondary)
     }
     .lineLimit(1)
 }
        .frame(width: size, alignment: circular ? .center : .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Square crimson play/pause button with a bright border and glow (site primary button).
struct BigPlayButton: View {
    let isPlaying: Bool
    var size: CGFloat = 56
    let action: () -> Void

    var body: some View {
        Button(action: action) {
     Image(systemName: isPlaying ? "pause.fill" : "play.fill")
  .font(.system(size: size * 0.38, weight: .bold))
  .foregroundStyle(Color(hex: 0xFFF4F4))
  .frame(width: size, height: size)
  .background(Palette.accentDeep)
  .overlay(Rectangle().strokeBorder(Color(hex: 0xFF8787), lineWidth: 1))
  .shadow(color: Palette.glow, radius: 12)
  .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(isPlaying ? Text("Pause") : Text("Lecture"))
    }
}

/// Primary action button (crimson fill, light border) or secondary (dark fill, red border).
struct MeloButtonStyle: ButtonStyle {
    var primary = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
     .font(.mono(.subheadline, weight: .bold))
     .textCase(.uppercase)
     .tracking(1)
     .foregroundStyle(primary ? Color(hex: 0xFFF4F4) : Color.primary)
     .padding(.horizontal, 18)
     .frame(minHeight: 44)
     .background(primary ? Palette.accentDeep : Color(hex: 0x120E11, opacity: 0.85))
     .overlay(Rectangle().strokeBorder(primary ? Color(hex: 0xFF8787) : Color(hex: 0x6B2020), lineWidth: 1))
     .shadow(color: primary ? Palette.glow : .clear, radius: configuration.isPressed ? 4 : 10)
     .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// Square filter chip (search categories, library filters).
struct Chip: View {
    let title: Text
    let isSelected: Bool
    let action: () -> Void

    init(_ title: LocalizedStringKey, isSelected: Bool, action: @escaping () -> Void) {
 self.init(text: Text(title), isSelected: isSelected, action: action)
    }

    init(_ title: LocalizedStringResource, isSelected: Bool, action: @escaping () -> Void) {
 self.init(text: Text(title), isSelected: isSelected, action: action)
    }

    init(text: Text, isSelected: Bool, action: @escaping () -> Void) {
        self.title = text
        self.isSelected = isSelected
 self.action = action
    }

    var body: some View {
        Button(action: action) {
     title
  .font(.mono(.caption, weight: .semibold))
  .textCase(.uppercase)
  .tracking(0.8)
  .foregroundStyle(isSelected ? Palette.accent : Color.primary)
  .padding(.horizontal, 12)
  .frame(height: 32)
  .meloPanel(highlighted: isSelected, fill: Palette.elevated)
 }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension View {
    /// Light haptic, honoring the user's setting.
    func meloHaptic<T: Equatable>(_ trigger: T, enabled: Bool) -> some View {
        sensoryFeedback(.impact(weight: .light), trigger: trigger) { _, _ in enabled }
    }
}
