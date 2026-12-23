import SwiftUI

/// Rotates its content while `isRunning`, and keeps the angle when it stops.
private struct Spinning<Content: View>: View {
    let isRunning: Bool
    var degreesPerSecond = 60.0
    @ViewBuilder let content: Content

    @State private var baseAngle = 0.0
    @State private var startedAt: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
 TimelineView(.animation(minimumInterval: 1 / 30, paused: startedAt == nil)) { context in
     content.rotationEffect(.degrees(angle(at: context.date)))
        }
        .onChange(of: isRunning && !reduceMotion, initial: true) { _, spins in
            if spins {
         startedAt = .now
     } else {
         baseAngle = angle(at: .now)
  startedAt = nil
     }
 }
    }

    private func angle(at date: Date) -> Double {
 let elapsed = startedAt.map { max(0, date.timeIntervalSince($0)) } ?? 0
        return (baseAngle + elapsed * degreesPerSecond).truncatingRemainder(dividingBy: 360)
    }
}

/// Hardtekk: cover bolted on a steel speaker, pulsing at a fixed 150 BPM (not the tempo of the track).
struct HardtekkSpeaker: View {
    let url: URL?
    let size: CGFloat
    let isPlaying: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let isStill = !isPlaying || reduceMotion
 ZStack {
     RoundedRectangle(cornerRadius: 6)
         .fill(LinearGradient(colors: [Color(hex: 0x3A413A), Color(hex: 0x141814)],
         startPoint: .topLeading, endPoint: .bottomTrailing))
     HazardStripes()
         .fill(Palette.accentDeep)
         .clipShape(RoundedRectangle(cornerRadius: 6).inset(by: 5).stroke(lineWidth: 10))
     bolts
     TimelineView(.animation(minimumInterval: 1 / 30, paused: isStill)) { context in
         cone.scaleEffect(isStill ? 1 : Self.kick(at: context.date))
     }
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.45), radius: 14, y: 8)
    }

    private var cone: some View {
 ZStack {
     Circle().fill(Color(hex: 0x0B0D0B))
     Circle().strokeBorder(Color(hex: 0x5A645A), lineWidth: size * 0.02)
     ArtworkView(url: url, size: size * 0.64, cornerStyle: .circle)
     Circle().strokeBorder(Palette.accentDeep, lineWidth: 3).frame(width: size * 0.65, height: size * 0.65)
        }
 .frame(width: size * 0.78, height: size * 0.78)
    }

    private var bolts: some View {
        ForEach(0..<4, id: \.self) { index in
     Circle()
         .fill(Color(hex: 0x98A298))
  .overlay(Rectangle().fill(.black.opacity(0.6)).frame(width: size * 0.03, height: 2)
      .rotationEffect(.degrees(Double(index) * 40 + 15)))
  .frame(width: size * 0.045, height: size * 0.045)
         .offset(x: size * (index.isMultiple(of: 2) ? -0.4 : 0.4), y: size * (index < 2 ? -0.4 : 0.4))
        }
    }

    /// Quick attack, then decay, like a kick drum.
    private static func kick(at date: Date) -> CGFloat {
 let beat = (date.timeIntervalSinceReferenceDate * 150 / 60).truncatingRemainder(dividingBy: 1)
 return 1 + 0.035 * pow(1 - beat, 3)
    }
}

/// Diagonal warning stripes.
struct HazardStripes: Shape {
    var width: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for x in stride(from: rect.minX - rect.height, to: rect.maxX, by: width * 2) {
     path.move(to: CGPoint(x: x, y: rect.maxY))
     path.addLine(to: CGPoint(x: x + rect.height, y: rect.minY))
            path.addLine(to: CGPoint(x: x + rect.height + width, y: rect.minY))
     path.addLine(to: CGPoint(x: x + width, y: rect.maxY))
     path.closeSubpath()
 }
        return path
    }
}

/// White Girl Music: instant photo with hearts and sparkles.
struct PolaroidStage: View {
    let url: URL?
    let size: CGFloat
    let isPlaying: Bool

    var body: some View {
        VStack(spacing: 0) {
     ArtworkView(url: url, size: size * 0.7, cornerStyle: .square)
         .padding(size * 0.04)
     Image(systemName: "heart.fill")
         .font(.system(size: size * 0.06))
  .foregroundStyle(Color(hex: 0xFF5C9E))
  .padding(.bottom, size * 0.04)
        }
        .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0xFFFBFC)))
        .shadow(color: Palette.accentDeep.opacity(0.5), radius: 18, y: 8)
 .overlay(alignment: .topTrailing) {
     sticker("sparkles", size: 0.15, color: Palette.second).offset(x: size * 0.07, y: -size * 0.05)
 }
        .overlay(alignment: .bottomLeading) {
     sticker("heart.fill", size: 0.13, color: Palette.accentDeep)
         .rotationEffect(.degrees(-18))
  .offset(x: -size * 0.06, y: size * 0.02)
        }
 .rotationEffect(.degrees(isPlaying ? 3 : -2))
        .scaleEffect(isPlaying ? 1 : 0.95)
    }

    private func sticker(_ name: String, size ratio: CGFloat, color: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: size * ratio, weight: .bold))
            .foregroundStyle(color)
     .shadow(color: .white, radius: 2)
    }
}

/// Disco: cover inside a turning ring of mirror tiles.
struct MirrorBallStage: View {
    let url: URL?
    let size: CGFloat
    let isPlaying: Bool

    var body: some View {
        ZStack {
     Circle().fill(Palette.second.opacity(isPlaying ? 0.55 : 0.2)).blur(radius: 36)
  .frame(width: size * 0.9, height: size * 0.9)
     Spinning(isRunning: isPlaying, degreesPerSecond: 14) {
  MirrorRing(gold: Palette.accentDeep, pink: Palette.second)
      .frame(width: size * 0.96, height: size * 0.96)
     }
     ArtworkView(url: url, size: size * 0.66, cornerStyle: .circle)
         .overlay(Circle().strokeBorder(Palette.accentDeep, lineWidth: 4))
        }
 .frame(width: size, height: size)
    }
}

private struct MirrorRing: View {
    let gold: Color
    let pink: Color

    var body: some View {
 Canvas { context, canvas in
            let center = CGPoint(x: canvas.width / 2, y: canvas.height / 2)
            let radius = min(canvas.width, canvas.height) / 2
            let tiles = 40
            for ring in 0..<3 {
  let outer = radius * (1 - CGFloat(ring) * 0.105)
         let inner = outer - radius * 0.095
  for tile in 0..<tiles {
      let start = Angle.degrees(Double(tile) * 360 / Double(tiles) + 0.6)
      let end = Angle.degrees(Double(tile + 1) * 360 / Double(tiles) - 0.6)
      var path = Path()
      path.addArc(center: center, radius: outer, startAngle: start, endAngle: end, clockwise: false)
      path.addArc(center: center, radius: inner, startAngle: end, endAngle: start, clockwise: true)
      path.closeSubpath()
      // Fixed pseudo-random shine, so that the rotation is visible.
      let shine = (tile * 7 + ring * 11) % 10
      let color: Color = shine == 0 ? .white : (shine % 3 == 0 ? pink : gold)
      context.fill(path, with: .color(color.opacity(0.35 + Double(10 - shine) * 0.06)))
         }
            }
        }
    }
}

/// Lo-fi: cassette with the cover as its label. The tape moves from one reel to the other.
struct CassetteStage: View {
    let url: URL?
    let size: CGFloat
    let isPlaying: Bool
    let progress: Double

    var body: some View {
        VStack(spacing: size * 0.035) {
     ArtworkView(url: url, size: size * 0.56, cornerStyle: .theme)
            HStack(spacing: size * 0.16) {
         reel(tape: 1 - progress)
         reel(tape: progress)
     }
     .padding(.horizontal, size * 0.05)
     .padding(.vertical, size * 0.02)
     .background(Capsule().fill(.black.opacity(0.45)))
        }
 .frame(width: size * 0.86, height: size * 0.94)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.elevated))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.second, lineWidth: 3))
        .shadow(color: .black.opacity(0.3), radius: 14, y: 8)
    }

    private func reel(tape: Double) -> some View {
 let side = size * 0.2
        return ZStack {
     Circle().fill(Color(hex: 0x4A3328))
  .frame(width: side * (0.62 + 0.38 * tape), height: side * (0.62 + 0.38 * tape))
     Spinning(isRunning: isPlaying, degreesPerSecond: 90) {
         ZStack {
      Circle().fill(Color(hex: 0xF4EFDF))
      ForEach(0..<3, id: \.self) { index in
   Capsule().fill(Color(hex: 0x2C3732))
       .frame(width: side * 0.07, height: side * 0.42)
       .rotationEffect(.degrees(Double(index) * 60))
      }
  }
         .frame(width: side * 0.5, height: side * 0.5)
     }
        }
        .frame(width: side, height: side)
    }
}

/// Seek bars of the Hardtekk, White Girl Music, Disco and Lo-fi themes.
enum ScrubberArt {
    private static var idle: GraphicsContext.Shading { .color(.primary.opacity(0.25)) }

    /// Kick drum waveform: tall attack, then decay.
    static func kicks(in context: GraphicsContext, size: CGSize, progress: Double, isDragging: Bool) {
 let step: CGFloat = 5
        let count = max(Int(size.width / step), 1)
 let full = size.height * (isDragging ? 0.95 : 0.75)
        for index in 0..<count {
     let decay = 1 - CGFloat(index % 8) / 8
     let height = max(4, full * decay * decay)
     let bar = CGRect(x: CGFloat(index) * step, y: (size.height - height) / 2, width: 3, height: height)
     let isOn = Double(index) / Double(count) < progress
            context.fill(Path(bar), with: isOn ? .style(.tint) : idle)
        }
    }

    /// Ribbon with a heart as its knob.
    static func heart(in context: GraphicsContext, size: CGSize, progress: Double, isDragging: Bool) {
        let y = size.height / 2
 let side: CGFloat = isDragging ? 32 : 24
 let x = min(max(size.width * progress, side / 2), max(size.width - side / 2, side / 2))
 context.fill(Path(roundedRect: CGRect(x: 0, y: y - 3, width: size.width, height: 6), cornerRadius: 3), with: idle)
        context.fill(Path(roundedRect: CGRect(x: 0, y: y - 3, width: x, height: 6), cornerRadius: 3), with: .style(.tint))
        let box = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
        context.fill(HeartShape().path(in: box), with: .style(.tint))
    }

    /// Row of dance floor lights.
    static func lights(in context: GraphicsContext, size: CGSize, progress: Double, isDragging: Bool) {
        let count = max(Int(size.width / 13), 2)
        let step = size.width / CGFloat(count)
        let current = min(Int(Double(count) * progress), count - 1)
        for index in 0..<count {
     let side: CGFloat = index == current ? (isDragging ? 20 : 15) : 7
     let dot = CGRect(x: (CGFloat(index) + 0.5) * step - side / 2, y: (size.height - side) / 2,
        width: side, height: side)
     context.fill(Path(ellipseIn: dot), with: index <= current ? .style(.tint) : idle)
 }
    }

    /// Tape stretched between two reels, which fill and empty with the track.
    static func tape(in context: GraphicsContext, size: CGSize, progress: Double, isDragging: Bool) {
 let y = size.height / 2
        let x = size.width * progress
        context.fill(Path(CGRect(x: 0, y: y - 1.5, width: size.width, height: 3)), with: idle)
 context.fill(Path(CGRect(x: 0, y: y - 1.5, width: x, height: 3)), with: .style(.tint))
        for (center, amount) in [(CGFloat(11), 1 - progress), (size.width - 11, progress)] {
     let radius = 5 + 6 * CGFloat(amount)
            let reel = CGRect(x: center - radius, y: y - radius, width: radius * 2, height: radius * 2)
            context.stroke(Path(ellipseIn: reel), with: .style(.tint), lineWidth: 2)
        }
 let height: CGFloat = isDragging ? 30 : 20
        let knobX = min(max(x, 4), max(size.width - 4, 4))
 context.fill(Path(roundedRect: CGRect(x: knobX - 4, y: y - height / 2, width: 8, height: height), cornerRadius: 3),
       with: .style(.tint))
    }
}

struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
     CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }
 var path = Path()
 path.move(to: point(0.5, 0.95))
        path.addCurve(to: point(0.5, 0.25), control1: point(-0.35, 0.4), control2: point(0.2, -0.2))
        path.addCurve(to: point(0.5, 0.95), control1: point(0.8, -0.2), control2: point(1.35, 0.4))
        path.closeSubpath()
 return path
    }
}
