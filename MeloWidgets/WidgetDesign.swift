import SwiftUI
import UIKit
import WidgetKit

/// Look of the widgets for each theme of the app (dark variant, same accents).
/// A custom theme keeps the drawings of the original it comes from, with its own colors.
enum WidgetSkin: String {
    case vinyl, poster, arcade, aurora, hardtekk, whitegirl, disco, lofi

    /// Colors of the custom theme, read again each time a widget is drawn.
    nonisolated(unsafe) private static var custom: SharedCustomTheme?

    static var current: WidgetSkin {
        custom = SharedCustomTheme.load()
        return WidgetSkin(rawValue: SharedTheme.current) ?? .vinyl
    }

    private static func color(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    var background: Color { Self.custom.map { Self.color($0.background) } ?? originalBackground }
    /// Second color of the background gradient.
    var glow: Color { Self.custom.map { Self.color($0.glow) } ?? originalGlow }
    var accent: Color { Self.custom.map { Self.color($0.accent) } ?? originalAccent }

    private var originalBackground: Color {
        switch self {
        case .vinyl: Color(red: 26 / 255, green: 18 / 255, blue: 13 / 255)
        case .poster: Color(red: 20 / 255, green: 20 / 255, blue: 20 / 255)
        case .arcade: Color(red: 8 / 255, green: 6 / 255, blue: 26 / 255)
        case .aurora: Color(red: 10 / 255, green: 18 / 255, blue: 36 / 255)
        case .hardtekk: Color(red: 10 / 255, green: 10 / 255, blue: 10 / 255)
        case .whitegirl: Color(red: 38 / 255, green: 6 / 255, blue: 26 / 255)
        case .disco: Color(red: 23 / 255, green: 10 / 255, blue: 36 / 255)
        case .lofi: Color(red: 26 / 255, green: 33 / 255, blue: 30 / 255)
        }
    }

    private var originalGlow: Color {
        switch self {
        case .vinyl: Color(red: 74 / 255, green: 44 / 255, blue: 24 / 255)
        case .poster: Color(red: 38 / 255, green: 36 / 255, blue: 34 / 255)
        case .arcade: Color(red: 52 / 255, green: 20 / 255, blue: 92 / 255)
        case .aurora: Color(red: 28 / 255, green: 74 / 255, blue: 98 / 255)
        case .hardtekk: Color(red: 60 / 255, green: 60 / 255, blue: 60 / 255)
        case .whitegirl: Color(red: 160 / 255, green: 18 / 255, blue: 95 / 255)
        case .disco: Color(red: 84 / 255, green: 36 / 255, blue: 122 / 255)
        case .lofi: Color(red: 59 / 255, green: 81 / 255, blue: 70 / 255)
        }
    }

    private var originalAccent: Color {
        switch self {
        case .vinyl: Color(red: 233 / 255, green: 162 / 255, blue: 59 / 255)
        case .poster: Color(red: 1, green: 106 / 255, blue: 85 / 255)
        case .arcade: Color(red: 1, green: 92 / 255, blue: 200 / 255)
        case .aurora: Color(red: 143 / 255, green: 240 / 255, blue: 208 / 255)
        case .hardtekk: Color(red: 255 / 255, green: 69 / 255, blue: 69 / 255)
        case .whitegirl: Color(red: 255 / 255, green: 124 / 255, blue: 196 / 255)
        case .disco: Color(red: 255 / 255, green: 209 / 255, blue: 102 / 255)
        case .lofi: Color(red: 169 / 255, green: 214 / 255, blue: 180 / 255)
        }
    }

    var secondary: Color { .white.opacity(0.68) }

    func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        switch self {
        case .vinyl: .system(size: size, weight: weight, design: .serif)
        case .poster: .system(size: size, weight: weight).width(.condensed)
        case .arcade: .system(size: size * 0.92, weight: weight, design: .monospaced)
        case .aurora: .system(size: size, weight: weight, design: .rounded)
        case .hardtekk: .system(size: size, weight: weight).width(.condensed)
        case .whitegirl: .system(size: size, weight: weight, design: .rounded)
        case .disco: .system(size: size, weight: weight, design: .serif)
        case .lofi: .system(size: size * 0.92, weight: weight, design: .monospaced)
        }
    }

    var titleWeight: Font.Weight {
        switch self {
        case .vinyl, .arcade: .bold
        case .poster: .black
        case .aurora: .medium
        case .hardtekk: .black
        case .whitegirl: .bold
        case .disco: .heavy
        case .lofi: .semibold
        }
    }

    /// Shape of covers and buttons, scaled to their size.
    func shape(side: CGFloat) -> AnyShape {
        switch self {
        case .vinyl: AnyShape(RoundedRectangle(cornerRadius: side * 0.08, style: .continuous))
        case .poster: AnyShape(Rectangle())
        case .arcade: AnyShape(CutCorners(cut: side * 0.14))
        case .aurora: AnyShape(RoundedRectangle(cornerRadius: side * 0.24, style: .continuous))
        case .hardtekk: AnyShape(RoundedRectangle(cornerRadius: 0, style: .continuous))
        case .whitegirl: AnyShape(RoundedRectangle(cornerRadius: side * 0.2, style: .continuous))
        case .disco: AnyShape(RoundedRectangle(cornerRadius: side * 0.14, style: .continuous))
        case .lofi: AnyShape(RoundedRectangle(cornerRadius: side * 0.09, style: .continuous))
        }
    }

    var buttonShape: AnyShape {
        switch self {
        case .vinyl, .aurora: AnyShape(Circle())
        case .poster: AnyShape(Rectangle())
        case .arcade: AnyShape(CutCorners(cut: 8))
        case .hardtekk: AnyShape(Rectangle())
        case .whitegirl: AnyShape(Circle())
        case .disco: AnyShape(Circle())
        case .lofi: AnyShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
    }
}

/// Two opposite corners cut, like the arcade panels of the app.
struct CutCorners: Shape {
    var cut: CGFloat

    func path(in r: CGRect) -> Path {
        let c = min(cut, min(r.width, r.height) / 2)
        var path = Path()
        path.move(to: CGPoint(x: r.minX + c, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
        path.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
        path.closeSubpath()
        return path
    }
}

// MARK: - Background

struct WidgetBackdrop: View {
    let skin: WidgetSkin

    var body: some View {
        ZStack {
            LinearGradient(colors: [skin.glow, skin.background], startPoint: .topTrailing, endPoint: .bottomLeading)
            Canvas { context, size in draw(in: &context, size: size) }
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        switch skin {
        case .vinyl:
            // Record grooves coming from the corner.
            let center = CGPoint(x: size.width, y: 0)
            for radius in stride(from: 24.0, to: size.width * 0.9, by: 9) {
                let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                context.stroke(Path(ellipseIn: rect), with: .color(skin.accent.opacity(0.09)), lineWidth: 1)
            }
        case .poster:
            // Printed dots, larger near the corner.
            let step = 11.0
            for x in stride(from: size.width * 0.45, through: size.width, by: step) {
                for y in stride(from: 0, through: size.height * 0.6, by: step) {
                    let strength = (x / size.width - 0.45) * (1 - y / (size.height * 0.6))
                    let dot = max(0, strength) * 13
                    context.fill(Path(ellipseIn: CGRect(x: x - dot / 2, y: y - dot / 2, width: dot, height: dot)),
                                 with: .color(skin.accent.opacity(0.35)))
                }
            }
        case .arcade:
            // Neon grid.
            var grid = Path()
            for x in stride(from: 0, through: size.width, by: 18) {
                grid.move(to: CGPoint(x: x, y: 0))
                grid.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: 0, through: size.height, by: 18) {
                grid.move(to: CGPoint(x: 0, y: y))
                grid.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(grid, with: .color(skin.accent.opacity(0.10)), lineWidth: 0.5)
        case .aurora:
            // Two soft lights.
            let lights: [(CGPoint, Color)] = [
                (CGPoint(x: size.width * 0.85, y: size.height * 0.05), skin.accent.opacity(0.38)),
                (CGPoint(x: size.width * 0.35, y: 0), Color(red: 0.55, green: 0.45, blue: 1).opacity(0.32)),
            ]
            for (center, color) in lights {
                context.fill(Path(CGRect(origin: .zero, size: size)),
                             with: .radialGradient(Gradient(colors: [color, .clear]), center: center,
                                                   startRadius: 0, endRadius: size.width * 0.55))
            }
        case .hardtekk:
            // Tall grey letters, then a burst of printed light.
            let word = context.resolve(Text(verbatim: "HARDTEKK")
                .font(.system(size: 100, weight: .black).width(.compressed)).foregroundStyle(.white.opacity(0.09)))
            let measured = word.measure(in: CGSize(width: 10_000, height: 1_000))
            var letters = context
            letters.scaleBy(x: size.width / measured.width, y: size.height / (measured.height * 0.6))
            letters.draw(word, at: CGPoint(x: 0, y: -measured.height * 0.2), anchor: .topLeading)
            for row in -6...6 {
                for column in -6...6 {
                    let dot = 7 * max(0, 1 - hypot(Double(row), Double(column)) / 6.5)
                    let spot = CGRect(x: size.width * 0.88 + Double(column) * 6 - dot / 2,
                                      y: size.height * 0.2 + Double(row) * 6 - dot / 2, width: dot, height: dot)
                    context.fill(Path(ellipseIn: spot), with: .color(.white.opacity(0.3)))
                }
            }
        case .whitegirl:
            // Rainbow edge of a CD, then sparkles.
            for (index, color) in [Color.white, skin.accent, .purple, .cyan].enumerated() {
                let radius = size.height * (0.42 + Double(index) * 0.07)
                let ring = CGRect(x: size.width - radius, y: -radius, width: radius * 2, height: radius * 2)
                context.stroke(Path(ellipseIn: ring), with: .color(color.opacity(0.22)), lineWidth: size.height * 0.05)
            }
            for index in 0..<18 {
                let x = CGFloat((index * 73) % 101) / 100 * size.width
                let y = CGFloat((index * 47) % 97) / 96 * size.height
                let side = CGFloat(2 + index % 4)
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: side, height: side)), with: .color(.white.opacity(0.4)))
            }
        case .disco:
            // Reflections spreading from the mirror ball.
            for ring in 1..<9 {
                for index in 0..<(5 + ring * 2) {
                    let angle = Double.pi / 2 * (Double(index) + 0.5) / Double(5 + ring * 2)
                    let radius = Double(ring) * 34
                    let spot = CGRect(x: size.width - radius * cos(angle), y: radius * sin(angle), width: 7, height: 5)
                    context.fill(Path(roundedRect: spot, cornerRadius: 1.5), with: .color(skin.accent.opacity(0.16)))
                }
            }
        case .lofi:
            // Rain.
            var rain = Path()
            for index in 0..<34 {
                let x = CGFloat((index * 61) % 103) / 102 * size.width
                let y = CGFloat((index * 37) % 89) / 88 * size.height
                rain.move(to: CGPoint(x: x, y: y))
                rain.addLine(to: CGPoint(x: x - 2.5, y: y + 13))
            }
            context.stroke(rain, with: .color(skin.accent.opacity(0.16)), lineWidth: 1.2)
        }
    }
}

// MARK: - Artwork

struct WidgetCover: View {
    let id: String?
    let side: CGFloat
    let skin: WidgetSkin

    var body: some View {
        content
            .frame(width: side, height: side)
            .clipShape(skin.shape(side: side))
            .overlay { skin.shape(side: side).stroke(.white.opacity(0.14), lineWidth: 1) }
            .accessibilityHidden(true)
    }

    @ViewBuilder private var content: some View {
        if let image = Self.image(for: id) {
            Image(uiImage: image).resizable().scaledToFill()
        } else {
            ZStack {
                LinearGradient(colors: [skin.accent, skin.glow], startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "music.note")
                    .font(.system(size: side * 0.38, weight: .bold))
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    }

    static func image(for id: String?) -> UIImage? {
        guard let id, let path = WidgetArtwork.url(for: id)?.path else { return nil }
        return UIImage(contentsOfFile: path)
    }
}

/// Main cover, with one detail per theme: record, hard shadow or neon glow.
struct HeroCover: View {
    let id: String?
    let side: CGFloat
    let skin: WidgetSkin

    var body: some View {
        switch skin {
        case .vinyl:
            ZStack(alignment: .leading) {
                record.offset(x: side * 0.24)
                WidgetCover(id: id, side: side, skin: skin).shadow(color: .black.opacity(0.5), radius: 5, x: 2)
            }
            .frame(width: side * 1.2, alignment: .leading)
        case .poster:
            WidgetCover(id: id, side: side - 6, skin: skin)
                .background { Rectangle().fill(skin.accent).offset(x: 6, y: 6) }
                .frame(width: side, height: side, alignment: .topLeading)
        case .arcade, .aurora:
            WidgetCover(id: id, side: side, skin: skin)
                .shadow(color: skin.accent.opacity(0.45), radius: 9)
        case .hardtekk:
            WidgetCover(id: id, side: side, skin: skin)
                .grayscale(1)
                .contrast(1.2)
        case .lofi:
            WidgetCover(id: id, side: side, skin: skin)
                .overlay { skin.shape(side: side).stroke(skin.accent, lineWidth: 2) }
        case .whitegirl, .disco:
            WidgetCover(id: id, side: side, skin: skin)
                .shadow(color: skin.accent.opacity(0.45), radius: 9)
        }
    }

    private var record: some View {
        ZStack {
            Circle().fill(.black)
            ForEach(1..<5) { ring in
                Circle().stroke(.white.opacity(0.13), lineWidth: 0.7).padding(CGFloat(ring) * side * 0.065)
            }
            Circle().fill(skin.accent).frame(width: side * 0.3)
            Circle().fill(.black).frame(width: side * 0.05)
        }
        .frame(width: side * 0.94, height: side * 0.94)
        .accessibilityHidden(true)
    }
}

// MARK: - Progress and buttons

/// Moves on its own while playing: no timeline update needed.
struct PlaybackProgress: View {
    let isPlaying: Bool
    let startedAt: Date?
    let elapsed: Double
    let duration: Double?
    let tint: Color

    var body: some View {
        if let duration, duration > 0 {
            if isPlaying, let startedAt {
                ProgressView(timerInterval: startedAt...startedAt.addingTimeInterval(duration), countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(tint)
            } else {
                ProgressView(value: min(max(elapsed, 0), duration), total: duration).tint(tint)
            }
        }
    }
}

struct PlayButton: View {
    let isPlaying: Bool
    let side: CGFloat
    let skin: WidgetSkin

    var body: some View {
        Button(intent: TogglePlayPauseIntent()) {
            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: side * 0.42, weight: .bold))
                .foregroundStyle(skin.background)
                .frame(width: side, height: side)
                .background(skin.accent, in: skin.buttonShape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(isPlaying ? "Pause" : "Lecture"))
    }
}

struct TransportControls: View {
    let isPlaying: Bool
    let skin: WidgetSkin
    var side: CGFloat = 34

    var body: some View {
        HStack(spacing: 14) {
            Button(intent: PreviousTrackIntent()) { icon("backward.fill") }
                .accessibilityLabel(Text("Précédent"))
            PlayButton(isPlaying: isPlaying, side: side, skin: skin)
            Button(intent: NextTrackIntent()) { icon("forward.fill") }
                .accessibilityLabel(Text("Suivant"))
        }
        .buttonStyle(.plain)
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: side * 0.44, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: side * 0.9, height: side)
            .contentShape(Rectangle())
    }
}
