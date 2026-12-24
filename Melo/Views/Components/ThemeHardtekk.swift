import SwiftUI

// Hardtekk: black and white marble, giant narrow letters, small red type, film grain and halftone light.

/// One word stretched to fill the whole area, like the title of a gym phonk cover.
struct GiantWord: View {
    let word: String
    var color = Color(hex: 0x8C8C8C)

    var body: some View {
        Canvas { context, size in
            let text = context.resolve(Text(word)
                .font(.system(size: 100, weight: .black).width(.compressed))
                .foregroundStyle(color))
            let measured = text.measure(in: CGSize(width: 10_000, height: 1_000))
            guard measured.width > 0, measured.height > 0 else { return }
            // Capitals use about 60 % of the line height: the empty space around them is cropped.
            context.scaleBy(x: size.width / measured.width, y: size.height / (measured.height * 0.6))
            context.draw(text, at: CGPoint(x: 0, y: -measured.height * 0.2), anchor: .topLeading)
        }
        .accessibilityHidden(true)
    }

    /// First word long enough to be read, in capitals.
    static func headline(title: String, artist: String) -> String {
        let words = (title + " " + artist).split { !$0.isLetter && !$0.isNumber }
        let word = words.first { $0.count >= 3 } ?? words.first ?? "HARDTEKK"
        return String(word.prefix(9)).uppercased()
    }
}

/// Fixed film grain: it never moves between two redraws.
struct FilmGrain: View {
    var count = 900

    var body: some View {
        Canvas { context, size in
            var light = Path(), dark = Path()
            for index in 0..<count {
                let x = CGFloat((index * 7919) % 10_007) / 10_007 * size.width
                let y = CGFloat((index * 6101) % 9_973) / 9_973 * size.height
                let dot = CGRect(x: x, y: y, width: 1.2, height: 1.2)
                if index.isMultiple(of: 2) { light.addRect(dot) } else { dark.addRect(dot) }
            }
            context.fill(light, with: .color(.white.opacity(0.13)))
            context.fill(dark, with: .color(.black.opacity(0.3)))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Burst of light made of printed dots.
struct HalftoneBurst: View {
    var color: Color = .white

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let step = side / 17
            var dots = Path()
            for row in -8...8 {
                for column in -8...8 {
                    let distance = hypot(Double(row), Double(column)) / 8.5
                    let diameter = step * 1.35 * CGFloat(max(0, 1 - distance))
                    guard diameter > 0.3 else { continue }
                    dots.addEllipse(in: CGRect(x: size.width / 2 + CGFloat(column) * step - diameter / 2,
                                               y: size.height / 2 + CGFloat(row) * step - diameter / 2,
                                               width: diameter, height: diameter))
                }
            }
            context.fill(dots, with: .color(color))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct MarbleBackdrop: View {
    var body: some View {
        let ink = Palette.second
        ZStack(alignment: .top) {
            RadialGradient(colors: [ink.opacity(0.2), .clear], center: .topTrailing, startRadius: 0, endRadius: 460)
            GiantWord(word: "HARDTEKK", color: ink.opacity(0.07))
                .frame(height: 330)
                .padding(.horizontal, 10)
                .padding(.top, 50)
            FilmGrain(count: 2_400)
        }
    }
}

/// Player: black and white cover in front of the giant title, with red credits in the corners.
/// The title hits with the kicks when the visualizer is on; the red spreads with the booster.
struct MonumentStage: View {
    let track: Track?
    let size: CGFloat
    let isPlaying: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let title = track?.title ?? "Hardtekk", artist = track?.artistName ?? "Melo"
        let sound = EqualizerSettings.shared.setup
        let isBoosted = sound.booster.isActive && track?.isLive != true
        let red = Color(hex: isBoosted ? 0xFF1020 : 0xFF3B3B)
        ZStack(alignment: .bottom) {
            Color(hex: 0x070707)
            KickPunch(isRunning: isPlaying && sound.showsVisualizer && !reduceMotion) {
                GiantWord(word: GiantWord.headline(title: title, artist: artist),
                          color: isBoosted ? Color(hex: 0xC4141F) : Color(hex: 0x8C8C8C))
                    .frame(width: size * 0.92, height: size * 0.8)
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.top, size * 0.08)
            ArtworkView(url: track?.artworkURL, size: size * 0.7, cornerStyle: .square)
                .grayscale(1)
                .contrast(1.25)
                .shadow(color: .black, radius: 26)
                .scaleEffect(isPlaying ? 1 : 0.94, anchor: .bottom)
            LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
            HalftoneBurst(color: isBoosted ? red : .white)
                .frame(width: size * 0.26, height: size * 0.26)
                .opacity(isPlaying ? 1 : 0.35)
                .position(x: size * 0.85, y: size * 0.72)
            FilmGrain()
            HStack {
                Text(artist)
                Spacer(minLength: 20)
                Text(title)
            }
            .font(.system(size: 11, weight: isBoosted ? .black : .bold))
            .textCase(.uppercase)
            .lineLimit(1)
            .foregroundStyle(red)
            .shadow(color: isBoosted ? red : .clear, radius: 6)
            .padding(.horizontal, size * 0.04)
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.top, size * 0.022)
            .accessibilityHidden(true)
        }
        .frame(width: size, height: size)
        .clipped()
        .overlay(Rectangle().strokeBorder(isBoosted ? red.opacity(0.8) : .white.opacity(0.16), lineWidth: isBoosted ? 2 : 1))
        .animation(.easeInOut(duration: 0.4), value: isBoosted)
    }
}

/// Marble column in front of a giant letter.
struct MonumentEmblem: View {
    let size: CGFloat

    var body: some View {
        let marble = LinearGradient(colors: [Color(hex: 0xF2F2F2), Color(hex: 0x8A8A8A), Color(hex: 0x2A2A2A)],
                                    startPoint: .leading, endPoint: .trailing)
        ZStack {
            Rectangle().fill(Color(hex: 0x070707))
            GiantWord(word: "HT", color: Color(hex: 0x707070)).padding(size * 0.08)
            VStack(spacing: size * 0.02) {
                Rectangle().fill(marble).frame(width: size * 0.5, height: size * 0.08)
                Rectangle().fill(marble).frame(width: size * 0.4, height: size * 0.05)
                HStack(spacing: size * 0.02) {
                    ForEach(0..<4, id: \.self) { _ in Rectangle().fill(marble) }
                }
                .frame(width: size * 0.32)
            }
            .padding(.top, size * 0.24)
            HalftoneBurst().frame(width: size * 0.4, height: size * 0.4).offset(x: size * 0.26, y: size * 0.18)
            Rectangle().fill(Color(hex: 0xE0202A)).frame(width: size * 0.24, height: size * 0.035)
                .offset(x: -size * 0.32, y: -size * 0.44)
        }
        .frame(width: size, height: size)
        .clipped()
    }
}

#Preview {
    VStack {
        MonumentStage(track: PreviewData.tracks.first, size: 320, isPlaying: true)
        MonumentEmblem(size: 90)
    }
    .meloEnvironment(AppEnvironment.preview())
}
