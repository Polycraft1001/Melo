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

/// Square symbol cover with a dark panel, colored border and glow (terminal style).
struct SymbolArtwork: View {
    var size: CGFloat
    let symbol: String
    var color: Color = Palette.accent

    var body: some View {
 ZStack {
     LinearGradient(colors: [color.opacity(0.35), Palette.playerBase], startPoint: .topLeading, endPoint: .bottomTrailing)
     Image(systemName: symbol)
  .font(.system(size: size * 0.38, weight: .bold))
  .foregroundStyle(color)
  .shadow(color: color.opacity(0.6), radius: size * 0.1)
 }
 .frame(width: size, height: size)
 .overlay(Rectangle().strokeBorder(color.opacity(0.8), lineWidth: 1))
 .accessibilityHidden(true)
    }
}

/// Artwork of the "Liked songs" collection.
struct LikedArtwork: View {
    var size: CGFloat
    var body: some View { SymbolArtwork(size: size, symbol: "heart.fill") }
}

/// Artwork of the history entry.
struct HistoryArtwork: View {
    var size: CGFloat
    var body: some View { SymbolArtwork(size: size, symbol: "clock.arrow.circlepath", color: Color(hex: 0x74E8FF)) }
}
