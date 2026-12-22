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

/// Symbol cover on a flat rind panel, with the corners chosen by the user.
struct SymbolArtwork: View {
    var size: CGFloat
    let symbol: String
    var color: Color = Palette.accentDeep

    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
 ZStack {
     Color(hex: 0x1D3328)
     Image(systemName: symbol)
  .font(.system(size: size * 0.38, weight: .bold))
  .foregroundStyle(color)
  
 }
 .frame(width: size, height: size)
 .clipShape(appearance.artworkCorners.shape(for: size))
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
    var body: some View { SymbolArtwork(size: size, symbol: "clock.arrow.circlepath", color: Palette.rind) }
}
