import SwiftUI

/// Async artwork with memory/disk cache, placeholder and user-selected corner style.
struct ArtworkView: View {
    let url: URL?
    var size: CGFloat
    /// Overrides the user's corner style (e.g. artists are always round).
    var cornerStyle: ArtworkCornerStyle?
    var placeholderSymbol = "music.note"

    @Environment(AppearanceSettings.self) private var appearance
    @State private var image: UIImage?

    var body: some View {
 let shape = (cornerStyle ?? appearance.artworkCorners).shape(for: size)
        ZStack {
     if let image {
  Image(uiImage: image)
      .resizable()
      .scaledToFill()
      .transition(.opacity)
     } else {
  Rectangle()
      .fill(.quaternary)
      .overlay {
   Image(systemName: placeholderSymbol)
.font(.system(size: size * 0.32, weight: .medium))
.foregroundStyle(.secondary)
      }
     }
 }
        .frame(width: size, height: size)
 .clipShape(shape)
 .contentShape(shape)
 .accessibilityHidden(true) // decorative: the row label describes the content
 .task(id: url) { await load() }
    }

    private func load() async {
 guard let url else { image = nil; return }
 if let cached = ImageLoader.shared.cachedImage(for: url) {
     image = cached
     return
 }
 image = nil
 guard let loaded = try? await ImageLoader.shared.image(for: url), !Task.isCancelled else { return }
        withAnimation(.easeOut(duration: 0.2)) { image = loaded }
    }
}

/// 2×2 mosaic of covers for local playlists.
struct PlaylistMosaicView: View {
    let urls: [URL]
    var size: CGFloat

    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
 let shape = appearance.artworkCorners.shape(for: size)
        Group {
     if urls.count >= 4 {
  let half = size / 2
  VStack(spacing: 0) {
      HStack(spacing: 0) {
   tile(urls[0], half)
   tile(urls[1], half)
      }
      HStack(spacing: 0) {
   tile(urls[2], half)
   tile(urls[3], half)
      }
  }
     } else {
  ArtworkView(url: urls.first, size: size, cornerStyle: .square, placeholderSymbol: "music.note.list")
     }
        }
        .frame(width: size, height: size)
 .clipShape(shape)
 .accessibilityHidden(true)
    }

    private func tile(_ url: URL, _ side: CGFloat) -> some View {
 ArtworkView(url: url, size: side, cornerStyle: .square)
    }
}

#Preview {
    HStack {
        ArtworkView(url: PreviewData.artwork, size: 120)
        ArtworkView(url: nil, size: 120)
        PlaylistMosaicView(urls: [], size: 120)
    }
    .environment(AppEnvironment.preview().appearance)
}
