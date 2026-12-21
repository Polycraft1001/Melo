import SwiftUI

enum ArtworkColor {
    /// Dominant, readable color of an artwork (cached images are reused).
    static func color(for url: URL?) async -> Color? {
        guard let url,
       let image = try? await ImageLoader.shared.image(for: url),
       let color = await ArtworkPalette.accentColor(for: image) else { return nil }
        return Color(uiColor: color)
    }
}

/// Vertical gradient from the artwork color to the background, behind detail headers.
struct ArtworkGradientBackground: View {
    let url: URL?
    /// Used when there is no artwork, or before its color is known.
    var fallback: Color = Palette.elevated
    var height: CGFloat = 440

    @State private var color: Color?

    var body: some View {
 VStack(spacing: 0) {
     LinearGradient(colors: [(color ?? fallback).opacity(0.85), Palette.background],
      startPoint: .top, endPoint: .bottom)
  .frame(height: height)
     Palette.background
 }
 .ignoresSafeArea()
 .animation(.easeInOut(duration: 0.5), value: color)
 .task(id: url) { color = await ArtworkColor.color(for: url) }
    }
}

/// Artwork of the "Liked songs" collection.
struct LikedArtwork: View {
    var size: CGFloat

    var body: some View {
 ZStack {
     LinearGradient(colors: [Color(hex: 0x450AF5), Color(hex: 0x8E8EE5), Color(hex: 0xC4EFD9)],
      startPoint: .topLeading, endPoint: .bottomTrailing)
     Image(systemName: "heart.fill")
  .font(.system(size: size * 0.38, weight: .bold))
  .foregroundStyle(.white)
 }
 .frame(width: size, height: size)
 .clipShape(RoundedRectangle(cornerRadius: max(3, size * 0.04), style: .continuous))
 .accessibilityHidden(true)
    }
}

/// Artwork of the history entry.
struct HistoryArtwork: View {
    var size: CGFloat

    var body: some View {
 ZStack {
     LinearGradient(colors: [Color(hex: 0x1E3264), Color(hex: 0x0D73EC)],
      startPoint: .topLeading, endPoint: .bottomTrailing)
     Image(systemName: "clock.arrow.circlepath")
  .font(.system(size: size * 0.38, weight: .bold))
  .foregroundStyle(.white)
 }
 .frame(width: size, height: size)
 .clipShape(RoundedRectangle(cornerRadius: max(3, size * 0.04), style: .continuous))
 .accessibilityHidden(true)
    }
}
