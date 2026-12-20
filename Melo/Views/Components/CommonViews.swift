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
  .font(.title3.bold())
  .accessibilityAddTraits(.isHeader)
     Spacer()
     if let action {
  Button(action.label, action: action.perform)
      .font(.subheadline)
     }
 }
 .padding(.horizontal)
    }
}

/// Large square card (artwork + 2 lines) for horizontal carousels.
struct ArtworkCard: View {
    let title: String
    let subtitle: String
    let artworkURL: URL?
    var mosaic: [URL]?
    var size: CGFloat = 148

    var body: some View {
 VStack(alignment: .leading, spacing: 6) {
     if let mosaic {
  PlaylistMosaicView(urls: mosaic, size: size)
     } else {
  ArtworkView(url: artworkURL, size: size)
     }
     VStack(alignment: .leading, spacing: 1) {
  Text(title)
      .font(.subheadline.weight(.medium))
      .foregroundStyle(.primary)
  Text(subtitle)
      .font(.caption)
      .foregroundStyle(.secondary)
     }
     .lineLimit(1)
 }
 .frame(width: size, alignment: .leading)
 .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Light haptic, honoring the user's setting.
    func meloHaptic<T: Equatable>(_ trigger: T, enabled: Bool) -> some View {
        sensoryFeedback(.impact(weight: .light), trigger: trigger) { _, _ in enabled }
    }
}
