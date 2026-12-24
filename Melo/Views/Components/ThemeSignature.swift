import SwiftUI

// Scenes of the signature themes. Like Hardtekk, each one has a giant word that hits with the kicks,
// a cover printed in the style of the theme, a light or a sticker in front, and small credits.

/// What a scene needs to be drawn.
struct SignatureScene {
    let art: SignatureArt
    let title: String
    let artist: String
    let size: CGFloat
    let colors: ThemeColors
    var isPlaying = false
    /// The word follows the kicks (visualizer on).
    var isPunching = false
    var isBoosted = false
    /// Small pictures of a theme stay still, without credits.
    var isEmblem = false

    var word: String { GiantWord.headline(title: title, artist: artist) }
    var coverSide: CGFloat { size * art.coverRatio }
}

/// Draws a scene around a square cover whose side is `scene.coverSide`.
struct SignatureScenery<Cover: View>: View {
    let scene: SignatureScene
    @ViewBuilder let cover: Cover

    var body: some View {
        let size = scene.size
        ZStack {
            SignatureBehind(scene: scene)
            SignatureCover(scene: scene) { cover }
                .scaleEffect(scene.isPlaying || scene.isEmblem ? 1 : 0.94)
            SignatureFront(scene: scene)
            if !scene.isEmblem { SignatureCredits(scene: scene) }
        }
        .frame(width: size, height: size)
        .clipped()
        .overlay {
            Rectangle().strokeBorder(scene.isBoosted ? scene.colors.fill : scene.colors.outline,
                                     lineWidth: scene.isBoosted ? 3 : 1)
        }
        .animation(.easeInOut(duration: 0.4), value: scene.isBoosted)
    }
}

/// Player of a signature theme.
struct SignatureStage: View {
    let art: SignatureArt
    let track: Track?
    let size: CGFloat
    let isPlaying: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let sound = EqualizerSettings.shared.setup
        let scene = SignatureScene(
            art: art, title: track?.title ?? art.word, artist: track?.artistName ?? "Melo", size: size,
            colors: Theme.skin.colors, isPlaying: isPlaying,
            isPunching: isPlaying && sound.showsVisualizer && !reduceMotion,
            isBoosted: sound.booster.isActive && track?.isLive != true)
        SignatureScenery(scene: scene) {
            ArtworkView(url: track?.artworkURL, size: scene.coverSide, cornerStyle: .square)
        }
    }
}

/// Small picture of a signature theme, for the theme picker.
struct SignatureEmblem: View {
    let art: SignatureArt
    let colors: ThemeColors
    let size: CGFloat

    var body: some View {
        let scene = SignatureScene(art: art, title: art.word, artist: "", size: size, colors: colors, isEmblem: true)
        SignatureScenery(scene: scene) {
            ZStack {
                LinearGradient(colors: [colors.fill, colors.second], startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "music.note")
                    .font(.system(size: scene.coverSide * 0.5, weight: .black))
                    .foregroundStyle(colors.onFill)
            }
            .frame(width: scene.coverSide, height: scene.coverSide)
        }
    }
}

/// Drawing that moves slowly, except in the small pictures.
private struct SceneCanvas: View {
    let isStill: Bool
    let draw: (GraphicsContext, CGSize, TimeInterval) -> Void

    var body: some View {
        if isStill {
            Canvas { context, size in draw(context, size, 0) }
        } else {
            MovingBackdrop { time in
                Canvas { context, size in draw(context, size, time) }
            }
        }
    }
}

// MARK: - Behind the cover

private struct SignatureBehind: View {
    let scene: SignatureScene

    var body: some View {
        ZStack {
            scene.colors.background
            drawing
        }
        .frame(width: scene.size, height: scene.size)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var drawing: some View {
        switch scene.art {
        case .acid: acid
        case .drift: drift
        case .warehouse: warehouse
        case .vapor: vapor
        case .metal: metal
        case .glitch: glitch
        case .manga: manga
        case .jazz: jazz
        case .cathedral: cathedral
        case .woodblock: woodblock
        }
    }

    /// Giant title, moved by the kicks. `y` is the distance from the middle, as a part of the scene.
    private func word(_ color: Color, height: CGFloat, y: CGFloat, width: CGFloat = 0.94) -> some View {
        KickPunch(isRunning: scene.isPunching) {
            GiantWord(word: scene.word, color: color)
                .frame(width: scene.size * width, height: scene.size * height)
        }
        .offset(y: scene.size * y)
    }

    private func canvas(_ draw: @escaping (GraphicsContext, CGSize, TimeInterval) -> Void) -> some View {
        SceneCanvas(isStill: scene.isEmblem, draw: draw)
    }

    private var acid: some View {
        let color = scene.colors.fill
        return ZStack {
            canvas { context, size, time in
                SignatureDraw.rings(in: context, size: size, color: color.opacity(0.28), time: time)
            }
            word(color, height: 0.52, y: -0.2)
        }
    }

    private var drift: some View {
        let first = scene.colors.fill, second = scene.colors.second
        return ZStack {
            LinearGradient(colors: [first.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom)
            word(first, height: 0.44, y: -0.22)
                .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.16, d: 1, tx: scene.size * 0.08, ty: 0))
            canvas { context, size, time in
                SignatureDraw.trails(in: context, size: size, first: first, second: second, time: time)
            }
        }
    }

    private var warehouse: some View {
        let light = scene.colors.second
        return ZStack {
            word(Color(hex: 0x54585C), height: 0.6, y: -0.08)
            canvas { context, size, time in
                SignatureDraw.lasers(in: context, size: size, color: light, time: time)
            }
            .blendMode(.screen)
        }
    }

    private var vapor: some View {
        let pink = scene.colors.fill, cyan = scene.colors.second
        return ZStack {
            LinearGradient(colors: [Color(hex: 0x24104F), Color(hex: 0x7A2A9E), Color(hex: 0xFF7FB6)],
                           startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.7))
            Canvas { context, size in
                let side = size.width * 0.74
                let box = CGRect(x: (size.width - side) / 2, y: size.height * 0.06, width: side, height: side)
                SignatureDraw.sun(in: context, box: box, top: Color(hex: 0xFFE45E), bottom: Color(hex: 0xFF3D9A))
            }
            Rectangle().fill(Color(hex: 0x1A0B3B))
                .frame(height: scene.size * 0.36)
                .frame(maxHeight: .infinity, alignment: .bottom)
            canvas { context, size, time in
                SignatureDraw.floor(in: context, size: size, horizon: 0.64, color: cyan, time: time)
            }
            word(.white.opacity(0.92), height: 0.2, y: -0.34)
                .shadow(color: pink, radius: 0, x: scene.size * 0.012, y: scene.size * 0.012)
        }
    }

    private var metal: some View {
        let chrome = LinearGradient(colors: [Color(hex: 0xF7F9FA), Color(hex: 0x6E747A), Color(hex: 0xE1E5E8),
                                             Color(hex: 0x3B3F43)], startPoint: .top, endPoint: .bottom)
        let fire = scene.colors.fill
        return ZStack {
            RadialGradient(colors: [fire.opacity(0.7), .clear], center: .bottom,
                           startRadius: 0, endRadius: scene.size * 0.8)
            chrome.mask { word(.white, height: 0.5, y: -0.2) }
            SpikeBurst(points: 26, inner: 0.62)
                .fill(Color.black)
                .overlay(SpikeBurst(points: 26, inner: 0.62).stroke(chrome, lineWidth: max(1, scene.size * 0.006)))
                .frame(width: scene.size * 0.92, height: scene.size * 0.92)
                .offset(y: scene.size * 0.1)
        }
    }

    private var glitch: some View {
        let shift = scene.size * (scene.isBoosted ? 0.035 : 0.018)
        return ZStack {
            word(scene.colors.second, height: 0.66, y: -0.1).offset(x: -shift)
            word(Color(hex: 0xFF2A6D), height: 0.66, y: -0.1).offset(x: shift)
            word(scene.colors.fill, height: 0.66, y: -0.1)
        }
    }

    private var manga: some View {
        let ink = scene.colors.second
        return ZStack {
            Canvas { context, size in
                SignatureDraw.speedLines(in: context, size: size, color: ink, hole: 0.72)
            }
            word(scene.colors.fill, height: 0.4, y: -0.25)
                .shadow(color: scene.colors.background, radius: 0, x: scene.size * 0.012, y: scene.size * 0.012)
                .shadow(color: ink, radius: 0, x: scene.size * 0.012, y: scene.size * 0.012)
        }
    }

    private var jazz: some View {
        let colors = [scene.colors.second, scene.colors.fill, Color(hex: 0x2F7FC4)]
        return ZStack {
            Canvas { context, size in SignatureDraw.keys(in: context, size: size, colors: colors) }
            word(scene.colors.second, height: 0.26, y: 0.33)
        }
    }

    private var cathedral: some View {
        let gold = scene.colors.fill
        let glass = [gold, scene.colors.second, Color(hex: 0xC2304A), Color(hex: 0x3F9E6B), Color(hex: 0x7A4FD0)]
        return ZStack {
            Spinning(isRunning: scene.isPlaying, degreesPerSecond: 5) {
                Canvas { context, size in
                    SignatureDraw.rose(in: context, size: size, lead: Color(hex: 0x120A1A), glass: glass)
                }
                .frame(width: scene.size * 1.06, height: scene.size * 1.06)
            }
            RadialGradient(colors: [.clear, scene.colors.background.opacity(0.85)], center: .center,
                           startRadius: scene.size * 0.28, endRadius: scene.size * 0.72)
            word(gold, height: 0.2, y: -0.37, width: 0.8)
                .shadow(color: .black, radius: scene.size * 0.02)
        }
    }

    private var woodblock: some View {
        let ink = scene.colors.second, paper = scene.colors.background
        return ZStack {
            Circle().fill(scene.colors.fill)
                .frame(width: scene.size * 0.72, height: scene.size * 0.72)
                .offset(x: scene.size * 0.12, y: -scene.size * 0.12)
            word(ink.opacity(0.9), height: 0.3, y: -0.28)
            Canvas { context, size in
                SignatureDraw.waves(in: context, size: size, top: 0.66, ink: ink, paper: paper)
            }
        }
    }
}

// MARK: - Cover

/// The cover, printed in the style of the theme.
private struct SignatureCover<Cover: View>: View {
    let scene: SignatureScene
    @ViewBuilder let cover: Cover

    var body: some View {
        styled.offset(y: scene.size * offset)
    }

    private var offset: CGFloat {
        switch scene.art {
        case .acid, .metal: 0.1
        case .drift, .manga, .woodblock: 0.09
        case .warehouse, .cathedral: 0.08
        case .vapor: 0.1
        case .glitch: 0.06
        case .jazz: -0.08
        }
    }

    @ViewBuilder private var styled: some View {
        let size = scene.size
        let line = max(1, size * 0.012)
        switch scene.art {
        case .acid:
            cover
                .overlay(Rectangle().strokeBorder(Color.black, lineWidth: line))
                .background { Rectangle().fill(scene.colors.second).offset(x: size * 0.03, y: size * 0.03) }
                .rotationEffect(.degrees(-6))
        case .drift:
            cover
                .contrast(1.15)
                .overlay(Rectangle().strokeBorder(Color.white.opacity(0.85), lineWidth: line * 0.4))
                .shadow(color: scene.colors.second.opacity(0.8), radius: size * 0.06)
        case .warehouse:
            cover
                .grayscale(0.85)
                .contrast(1.25)
                .overlay(Rectangle().strokeBorder(Color(hex: 0x8A9096), lineWidth: line))
                .shadow(color: .black, radius: size * 0.06)
        case .vapor:
            cover
                .overlay(Rectangle().strokeBorder(scene.colors.second, lineWidth: line * 0.7))
                .shadow(color: scene.colors.fill.opacity(0.9), radius: size * 0.05)
        case .metal:
            cover
                .grayscale(0.9)
                .contrast(1.35)
                .overlay(Rectangle().strokeBorder(Color(hex: 0xC8CDD2), lineWidth: line * 0.7))
                .shadow(color: scene.colors.fill, radius: size * 0.04)
        case .glitch:
            ZStack {
                cover.colorMultiply(scene.colors.second).offset(x: -size * 0.025, y: size * 0.01)
                cover.colorMultiply(Color(hex: 0xFF2A6D)).offset(x: size * 0.025, y: -size * 0.01)
                cover.contrast(1.15)
            }
        case .manga:
            cover
                .grayscale(1)
                .contrast(1.5)
                .overlay(Rectangle().strokeBorder(Color.black, lineWidth: line * 1.3))
                .background { Rectangle().fill(.white).padding(-line * 1.2) }
                .rotationEffect(.degrees(3))
        case .jazz:
            cover
                .grayscale(1)
                .contrast(1.25)
                .colorMultiply(Color(hex: 0x8FC4FF))
        case .cathedral:
            cover
                .clipShape(GothicArch())
                .overlay(GothicArch().stroke(scene.colors.fill, lineWidth: line * 1.2))
                .shadow(color: .black.opacity(0.9), radius: size * 0.05)
        case .woodblock:
            cover
                .saturation(0.7)
                .padding(line * 1.4)
                .background(scene.colors.surface)
                .overlay(Rectangle().strokeBorder(scene.colors.second, lineWidth: line * 0.5))
        }
    }
}

// MARK: - In front of the cover

private struct SignatureFront: View {
    let scene: SignatureScene

    var body: some View {
        ZStack { drawing }
            .frame(width: scene.size, height: scene.size)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var grain: some View { FilmGrain(count: Int(min(scene.size * 2.6, 900))) }

    @ViewBuilder private var drawing: some View {
        let size = scene.size
        let first = scene.colors.fill, second = scene.colors.second
        switch scene.art {
        case .acid:
            Spinning(isRunning: scene.isPlaying, degreesPerSecond: 24) { AcidSmiley(size: size * 0.32, color: first) }
                .position(x: size * 0.82, y: size * 0.8)
        case .drift:
            LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
            HStack(spacing: size * 0.02) {
                ForEach(0..<4, id: \.self) { index in
                    Image(systemName: "chevron.right").opacity(0.4 + Double(index) * 0.2)
                }
            }
            .font(.system(size: size * 0.09, weight: .black))
            .foregroundStyle(second)
            .position(x: size * 0.78, y: size * 0.88)
            grain
        case .warehouse:
            VStack {
                tape(first)
                Spacer(minLength: 0)
                tape(first)
            }
            grain
        case .vapor:
            SparkleShape().fill(.white).frame(width: size * 0.14, height: size * 0.14)
                .position(x: size * 0.77, y: size * 0.36)
            SparkleShape().fill(second).frame(width: size * 0.09, height: size * 0.09)
                .position(x: size * 0.22, y: size * 0.78)
            Scanlines().opacity(0.35)
        case .metal:
            SceneCanvas(isStill: scene.isEmblem) { context, canvas, time in
                SignatureDraw.embers(in: context, size: canvas, color: Color(hex: 0xFFB347), time: time)
            }
            grain
        case .glitch:
            Canvas { context, canvas in SignatureDraw.tears(in: context, size: canvas, first: first, second: second) }
            Scanlines()
        case .manga:
            HalftoneBurst(color: .black)
                .frame(width: size * 0.34, height: size * 0.34)
                .position(x: size * 0.12, y: size * 0.86)
            ZStack {
                SpikeBurst(points: 14, inner: 0.66).fill(Color.white)
                SpikeBurst(points: 14, inner: 0.66).stroke(Color.black, lineWidth: max(1, size * 0.01))
                Text(verbatim: "ドン!")
                    .font(.system(size: size * 0.09, weight: .black))
                    .foregroundStyle(Color.black)
            }
            .frame(width: size * 0.36, height: size * 0.3)
            .rotationEffect(.degrees(10))
            .position(x: size * 0.82, y: size * 0.8)
        case .jazz:
            Circle().fill(first)
                .frame(width: size * 0.2, height: size * 0.2)
                .overlay {
                    Text(verbatim: "33⅓")
                        .font(.system(size: size * 0.065, weight: .heavy).width(.condensed))
                        .foregroundStyle(scene.colors.onFill)
                }
                .position(x: size * 0.84, y: size * 0.17)
            grain
        case .cathedral:
            // Light falling through the window.
            LinearGradient(colors: [first.opacity(0.34), .clear], startPoint: .topTrailing, endPoint: .center)
                .blendMode(.screen)
        case .woodblock:
            RoundedRectangle(cornerRadius: size * 0.012).fill(first)
                .frame(width: size * 0.1, height: size * 0.17)
                .overlay {
                    Text(verbatim: "音\n楽")
                        .font(.system(size: size * 0.058, weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                }
                .position(x: size * 0.89, y: size * 0.56)
            grain.opacity(0.5)
        }
    }

    private func tape(_ color: Color) -> some View {
        Canvas { context, canvas in SignatureDraw.hazard(in: context, size: canvas, color: color) }
            .frame(height: scene.size * 0.06)
    }
}

/// Artist and title in small letters, on a strip that keeps them readable.
private struct SignatureCredits: View {
    let scene: SignatureScene

    var body: some View {
        let isAtTop = scene.art != .cathedral && scene.art != .jazz
        HStack {
            Text(scene.artist)
            Spacer(minLength: 20)
            Text(scene.title)
        }
        .font(.system(size: 11, weight: scene.isBoosted ? .black : .bold))
        .textCase(.uppercase)
        .lineLimit(1)
        .foregroundStyle(scene.colors.accent)
        .padding(.horizontal, scene.size * 0.035)
        .padding(.vertical, 3)
        .background(scene.colors.background.opacity(0.86))
        .padding(.vertical, scene.art == .warehouse ? scene.size * 0.06 : 0)
        .frame(maxHeight: .infinity, alignment: isAtTop ? .top : .bottom)
        .accessibilityHidden(true)
    }
}

// MARK: - Background of the screens

/// Quiet version of the scene, behind every screen.
struct SignatureBackdrop: View {
    let art: SignatureArt

    var body: some View {
        let ink = Palette.second
        ZStack(alignment: .top) {
            drawing
            GiantWord(word: art.word, color: ink.opacity(0.08))
                .frame(height: 330)
                .padding(.horizontal, 10)
                .padding(.top, 50)
            if hasGrain { FilmGrain(count: 2_000) }
        }
    }

    private var hasGrain: Bool {
        switch art {
        case .drift, .warehouse, .metal, .jazz, .woodblock: true
        case .acid, .vapor, .glitch, .manga, .cathedral: false
        }
    }

    @ViewBuilder private var drawing: some View {
        let first = Palette.accentDeep, second = Palette.second, paper = Palette.background
        switch art {
        case .acid:
            SceneCanvas(isStill: false) { context, size, time in
                SignatureDraw.rings(in: context, size: size, color: first.opacity(0.07), time: time)
            }
        case .drift:
            LinearGradient(colors: [first.opacity(0.32), .clear], startPoint: .top, endPoint: .center)
            SceneCanvas(isStill: false) { context, size, time in
                SignatureDraw.trails(in: context, size: size, first: first, second: second, time: time)
            }
            .opacity(0.22)
        case .warehouse:
            SceneCanvas(isStill: false) { context, size, time in
                SignatureDraw.lasers(in: context, size: size, color: second, time: time)
            }
            .opacity(0.2)
        case .vapor:
            LinearGradient(colors: [Color(hex: 0x7A2A9E).opacity(0.5), first.opacity(0.14), .clear],
                           startPoint: .top, endPoint: .bottom)
            SceneCanvas(isStill: false) { context, size, time in
                SignatureDraw.floor(in: context, size: size, horizon: 0.6, color: second, time: time)
            }
            .opacity(0.22)
        case .metal:
            RadialGradient(colors: [first.opacity(0.32), .clear], center: .bottom, startRadius: 0, endRadius: 520)
            SceneCanvas(isStill: false) { context, size, time in
                SignatureDraw.embers(in: context, size: size, color: first, time: time)
            }
            .opacity(0.6)
        case .glitch:
            Canvas { context, size in SignatureDraw.tears(in: context, size: size, first: first, second: second) }
                .opacity(0.16)
            Scanlines().opacity(0.5)
        case .manga:
            Canvas { context, size in SignatureDraw.speedLines(in: context, size: size, color: second, hole: 1.25) }
                .opacity(0.1)
        case .jazz:
            Canvas { context, size in
                SignatureDraw.keys(in: context, size: CGSize(width: size.width, height: 300),
                                   colors: [second, first, Color(hex: 0x2F7FC4)])
            }
            .opacity(0.13)
        case .cathedral:
            let glass = [first, second, Color(hex: 0xC2304A), Color(hex: 0x3F9E6B), Color(hex: 0x7A4FD0)]
            Canvas { context, size in
                var layer = context
                layer.translateBy(x: 0, y: -size.width * 0.35)
                SignatureDraw.rose(in: layer, size: CGSize(width: size.width, height: size.width), lead: paper, glass: glass)
            }
            .opacity(0.24)
        case .woodblock:
            Circle().fill(first.opacity(0.16)).frame(width: 260, height: 260).offset(x: 90, y: 60)
            Canvas { context, size in
                SignatureDraw.waves(in: context, size: size, top: 0.8, ink: second, paper: paper)
            }
            .opacity(0.14)
        }
    }
}

#Preview {
    ScrollView {
        ForEach(SignatureArt.allCases) { art in
            HStack {
                SignatureStage(art: art, track: PreviewData.tracks.first, size: 260, isPlaying: true)
                SignatureEmblem(art: art, colors: ThemeLook(SignatureThemes.theme(art)).colors, size: 64)
            }
        }
    }
    .meloEnvironment(AppEnvironment.preview())
}
