import SwiftUI

/// Pressable style with a subtle scale, used by artwork cards and player controls.
struct PressableButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.94

    func makeBody(configuration: Configuration) -> some View {
 configuration.label
     .scaleEffect(configuration.isPressed ? scale : 1)
     .opacity(configuration.isPressed ? 0.85 : 1)
     .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Section header used on Home and detail pages.
struct SectionHeader: View {
    let title: LocalizedStringKey
    var action: (label: LocalizedStringKey, perform: () -> Void)?

    var body: some View {
 HStack(alignment: .firstTextBaseline) {
     Text(title)
         .font(.title2.bold())
         .accessibilityAddTraits(.isHeader)
     Spacer()
     if let action {
  Button(action.label, action: action.perform)
      .font(.footnote.weight(.semibold))
      .foregroundStyle(Palette.textSecondary)
     }
        }
        .padding(.horizontal, 16)
    }
}

/// Large square (or circular, for artists) card with 2 lines, for horizontal shelves.
struct ArtworkCard: View {
    let title: String
    let subtitle: String
    let artworkURL: URL?
    var mosaic: [URL]?
    var size: CGFloat = 148
    var circular = false

    var body: some View {
        VStack(alignment: circular ? .center : .leading, spacing: 8) {
     if let mosaic {
  PlaylistMosaicView(urls: mosaic, size: size)
     } else {
  ArtworkView(url: artworkURL, size: size, cornerStyle: circular ? .circle : .square)
     }
     VStack(alignment: circular ? .center : .leading, spacing: 2) {
         Text(title)
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(.primary)
  Text(subtitle)
      .font(.caption)
      .foregroundStyle(Palette.textSecondary)
     }
     .lineLimit(1)
        }
 .frame(width: size, alignment: circular ? .center : .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Round accent play/pause button of collection headers.
struct BigPlayButton: View {
    let isPlaying: Bool
    var size: CGFloat = 56
    let action: () -> Void

    var body: some View {
        Button(action: action) {
     Image(systemName: isPlaying ? "pause.fill" : "play.fill")
         .font(.system(size: size * 0.4, weight: .bold))
         .foregroundStyle(.black)
         .offset(x: isPlaying ? 0 : size * 0.03)
         .frame(width: size, height: size)
  .background(Circle().fill(.tint))
         .contentTransition(.symbolEffect(.replace))
 }
        .buttonStyle(PressableButtonStyle())
 .accessibilityLabel(isPlaying ? Text("Pause") : Text("Lecture"))
    }
}

/// Capsule filter chip (search categories, library filters).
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
         .font(.subheadline.weight(.medium))
  .foregroundStyle(isSelected ? Color.black : Color.primary)
         .padding(.horizontal, 14)
  .frame(height: 32)
  .background(Capsule().fill(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(Palette.elevated)))
        }
        .buttonStyle(PressableButtonStyle(scale: 0.96))
 .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension View {
    /// Light haptic, honoring the user's setting.
    func meloHaptic<T: Equatable>(_ trigger: T, enabled: Bool) -> some View {
 sensoryFeedback(.impact(weight: .light), trigger: trigger) { _, _ in enabled }
    }
}
