import SwiftUI

/// Cover of a playlist or an album, staged like the player of the current theme:
/// record coming out of its sleeve, cassette, poster, neon screen...
struct CollectionCover<Cover: View>: View {
    let title: String
    /// Size of `cover`.
    var size: CGFloat = 230
    @ViewBuilder let cover: Cover

    @State private var isOut = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        staged
            .onAppear {
                withAnimation(reduceMotion ? nil : .spring(response: 0.9, dampingFraction: 0.8).delay(0.15)) {
                    isOut = true
                }
            }
    }

    @ViewBuilder private var staged: some View {
        switch Theme.skin.stage {
        case .cover:
            cover.shadow(color: .black.opacity(0.5), radius: 24, y: 12)
        case .turntable:
            sleeve { VinylDisc(size: size * 0.94).overlay(Circle().fill(Palette.accentDeep).padding(size * 0.31)) }
        case .disc:
            sleeve { ShinyDisc(size: size * 0.94) }
        case .polaroid:
            VStack(spacing: 0) {
                cover
                Text(title)
                    .font(.system(size: 15, weight: .medium, design: Theme.skin.fontDesign))
                    .foregroundStyle(Color(hex: 0x2B2B2B))
                    .lineLimit(1)
                    .frame(width: size, height: 44)
                    .accessibilityHidden(true)
            }
            .padding([.horizontal, .top], 12)
            .background(Color(hex: 0xFBFAF6))
            .rotationEffect(.degrees(isOut ? -2.5 : 0))
            .shadow(color: .black.opacity(0.35), radius: 14, y: 8)
        case .poster:
            cover
                .overlay(Rectangle().strokeBorder(Palette.borderSoft, lineWidth: 4))
                .background { Rectangle().fill(Palette.accentDeep).offset(x: isOut ? 12 : 0, y: isOut ? 12 : 0) }
                .overlay(alignment: .top) {
                    Rectangle().fill(Palette.second.opacity(0.75))
                        .frame(width: 84, height: 24)
                        .rotationEffect(.degrees(3))
                        .offset(y: -12)
                }
                .rotationEffect(.degrees(isOut ? -3 : 0))
                .padding(.vertical, 14)
        case .screen:
            cover
                .overlay { Scanlines() }
                .overlay(Rectangle().strokeBorder(Palette.second, lineWidth: 3))
                .shadow(color: Palette.second.opacity(isOut ? 0.7 : 0), radius: 18)
        case .halo:
            cover
                .background { cover.blur(radius: 38).opacity(isOut ? 0.9 : 0) }
                .padding(.vertical, 10)
        case .monument:
            ZStack(alignment: .bottom) {
                GiantWord(word: GiantWord.headline(title: title, artist: ""), color: Palette.second.opacity(0.45))
                    .frame(width: size * 1.36, height: size * 0.85)
                    .frame(maxHeight: .infinity, alignment: .top)
                cover.grayscale(1).contrast(1.2)
                    .scaleEffect(0.86, anchor: .bottom)
                    .shadow(color: .black.opacity(0.6), radius: 20)
                    .offset(y: isOut ? 0 : 24)
            }
            .frame(width: size * 1.36, height: size * 1.12)
        case .mirrorBall:
            cover
                .overlay(alignment: .topTrailing) {
                    MirrorBallEmblem(colors: Theme.skin.colors, size: size * 0.42)
                        .frame(width: size * 0.42, height: size * 0.42)
                        .offset(x: size * 0.17, y: isOut ? -size * 0.05 : -size * 0.4)
                }
                .shadow(color: Palette.second.opacity(0.5), radius: 24)
        case .cassette:
            cassette
        case .acid, .drift, .warehouse, .vapor, .metal, .glitch, .manga, .jazz, .cathedral, .woodblock:
            if let art = Theme.skin.stage.signature { signature(art) }
        }
    }

    /// Same scene as in the player, with the name of the playlist or album as its giant word.
    private func signature(_ art: SignatureArt) -> some View {
        let scene = SignatureScene(art: art, title: title, artist: "", size: size * 1.35,
                                   colors: Theme.skin.colors, isPlaying: isOut)
        return SignatureScenery(scene: scene) {
            cover
                .scaleEffect(scene.coverSide / size)
                .frame(width: scene.coverSide, height: scene.coverSide)
        }
    }

    /// The disc slides out on the right.
    private func sleeve(@ViewBuilder disc: () -> some View) -> some View {
        let travel = size * 0.3
        return ZStack {
            disc()
                .rotationEffect(.degrees(isOut ? 120 : 0))
                .offset(x: isOut ? travel : 0)
            cover.shadow(color: .black.opacity(0.45), radius: 12, x: 5)
        }
        // Centers the sleeve and its disc together.
        .offset(x: isOut ? -travel / 2 : 0)
        .shadow(color: .black.opacity(0.3), radius: 16, y: 10)
    }

    private var cassette: some View {
        let label = size * 0.76
        return VStack(spacing: 10) {
            cover.scaleEffect(0.76).frame(width: label, height: label)
            HStack(spacing: size * 0.2) {
                CassetteReel(size: size * 0.17, isRunning: false).rotationEffect(.degrees(isOut ? 180 : 0))
                CassetteReel(size: size * 0.17, isRunning: false).rotationEffect(.degrees(isOut ? 180 : 0))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .background(Capsule().fill(.black.opacity(0.45)))
        }
        .padding(16)
        .frame(width: size * 1.12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Palette.elevated))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Palette.second, lineWidth: 3))
        .shadow(color: .black.opacity(0.3), radius: 14, y: 8)
    }
}

/// Hub of a cassette.
struct CassetteReel: View {
    let size: CGFloat
    let isRunning: Bool

    var body: some View {
        Spinning(isRunning: isRunning, degreesPerSecond: 90) {
            ZStack {
                Circle().fill(Color(hex: 0xF4EFDF))
                ForEach(0..<3, id: \.self) { index in
                    Capsule().fill(Color(hex: 0x2C3732))
                        .frame(width: size * 0.14, height: size * 0.82)
                        .rotationEffect(.degrees(Double(index) * 60))
                }
            }
            .frame(width: size, height: size)
        }
    }
}

/// Lines of an old screen.
struct Scanlines: View {
    var body: some View {
        Canvas { context, size in
            for y in stride(from: CGFloat(0), to: size.height, by: 4) {
                context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1.2)), with: .color(.black.opacity(0.28)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Color of a cover, fading over the background of the theme.
struct ArtworkTint: View {
    let url: URL?
    @State private var color: Color?

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [(color ?? .clear).opacity(0.6), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 480)
            Spacer(minLength: 0)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .animation(.easeInOut(duration: 0.5), value: color)
        .task(id: url) { color = await ArtworkColor.color(for: url) }
    }
}

extension View {
    /// Same as `meloListStyle`, with the color of the cover at the top.
    func meloCollectionStyle(artworkURL: URL?) -> some View {
        self
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background {
                ZStack {
                    ThemeBackground()
                    ArtworkTint(url: artworkURL)
                }
            }
    }
}

#Preview {
    CollectionCover(title: "Melo") { ArtworkView(url: PreviewData.artwork, size: 230) }
        .meloEnvironment(AppEnvironment.preview())
}
