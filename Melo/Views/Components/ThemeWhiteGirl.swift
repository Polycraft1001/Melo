import SwiftUI

// White Girl Music: 2000s pop star bedroom. Hot pink, shiny CD, rhinestones, satin bow and lip gloss.

/// Satin bow: two loops and two tails.
struct BowShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for isMirrored in [false, true] {
     func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
         CGPoint(x: rect.minX + (isMirrored ? 1 - x : x) * rect.width, y: rect.minY + y * rect.height)
     }
     path.move(to: point(0.5, 0.42))
     path.addCurve(to: point(0.98, 0.36), control1: point(0.62, 0), control2: point(1, 0))
            path.addCurve(to: point(0.5, 0.42), control1: point(0.98, 0.72), control2: point(0.64, 0.7))
     path.closeSubpath()
     path.move(to: point(0.5, 0.42))
     path.addCurve(to: point(0.82, 1), control1: point(0.62, 0.6), control2: point(0.7, 0.8))
     path.addLine(to: point(0.68, 0.92))
     path.addLine(to: point(0.6, 1))
     path.addCurve(to: point(0.5, 0.42), control1: point(0.57, 0.8), control2: point(0.53, 0.6))
     path.closeSubpath()
        }
        return path
    }
}

struct SatinBow: View {
    let width: CGFloat

    var body: some View {
        let height = width * 0.78
        ZStack {
            BowShape().fill(LinearGradient(colors: [Color(hex: 0xFF9AD2), Color(hex: 0xF0148C)],
        startPoint: .top, endPoint: .bottom))
     BowShape().stroke(.white.opacity(0.7), lineWidth: max(1, width * 0.015))
            Ellipse().fill(Color(hex: 0xD6006F))
         .frame(width: width * 0.17, height: height * 0.24)
  .offset(y: -height * 0.08)
        }
 .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}

/// Back of a CD, with its rainbow reflections.
struct ShinyDisc: View {
    let size: CGFloat

    var body: some View {
        ZStack {
     Circle().fill(AngularGradient(colors: [
         Color(hex: 0xFFC1E3), Color(hex: 0xE3E8FF), Color(hex: 0xC5FFF1), Color(hex: 0xFFF7C2),
         Color(hex: 0xFF9FD4), Color(hex: 0xD9C7FF), Color(hex: 0xFFFFFF), Color(hex: 0xFFC1E3)
     ], center: .center))
     Circle().strokeBorder(.white.opacity(0.9), lineWidth: size * 0.012)
     Circle().stroke(.white.opacity(0.6), lineWidth: 1).padding(size * 0.12)
     Circle().fill(Color(hex: 0xFF3DA5)).frame(width: size * 0.3, height: size * 0.3)
     Circle().fill(.white).frame(width: size * 0.1, height: size * 0.1)
 }
        .frame(width: size, height: size)
    }
}

struct PopStarBackdrop: View {
    var body: some View {
        let pink = Palette.accentDeep, lilac = Palette.second
        ZStack {
     LinearGradient(colors: [pink.opacity(0.42), lilac.opacity(0.12), .clear], startPoint: .top, endPoint: .bottom)
     Canvas { context, size in
         for index in 0..<16 {
      // Soft party lights, out of focus.
      let x = CGFloat((index * 67) % 101) / 100 * size.width
      let y = CGFloat((index * 43) % 97) / 96 * size.height
      let side = CGFloat(34 + (index * 19) % 70)
      let box = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
      context.fill(Path(ellipseIn: box), with: .color((index.isMultiple(of: 2) ? pink : .white).opacity(0.09)))
         }
  for index in 0..<26 {
      let x = CGFloat((index * 73) % 101) / 100 * size.width
      let y = CGFloat((index * 47) % 97) / 96 * size.height
      let side = CGFloat(8 + (index * 5) % 15)
      let box = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
      context.fill(SparkleShape().path(in: box),
     with: .color((index.isMultiple(of: 3) ? .white : pink).opacity(0.45)))
         }
     }
        }
    }
}

/// Player: cover in a rhinestone frame, CD turning behind it and a bow on top.
struct PopStarStage: View {
    let url: URL?
    let size: CGFloat
    let isPlaying: Bool

    var body: some View {
 let cover = size * 0.68
        ZStack {
            Spinning(isRunning: isPlaying, degreesPerSecond: 80) { ShinyDisc(size: size * 0.7) }
         .shadow(color: Color(hex: 0xF0148C).opacity(0.4), radius: 14)
         .offset(x: size * (isPlaying ? 0.14 : 0.06))
     ArtworkView(url: url, size: cover, cornerStyle: .theme)
         .overlay(Rhinestones().padding(-size * 0.012))
         .shadow(color: Color(hex: 0x7A0045).opacity(0.35), radius: 14, y: 8)
         .overlay(alignment: .top) { SatinBow(width: size * 0.36).offset(y: -size * 0.13) }
  .offset(x: -size * 0.1, y: size * 0.05)
 }
        .frame(width: size, height: size)
    }
}

/// Row of small stones around a square.
private struct Rhinestones: View {
    var body: some View {
        Canvas { context, size in
     let count = 24
     let stone = size.width / CGFloat(count) * 0.8
     func draw(_ x: CGFloat, _ y: CGFloat, _ index: Int) {
         let box = CGRect(x: x - stone / 2, y: y - stone / 2, width: stone, height: stone)
         let color = Color(hex: index.isMultiple(of: 3) ? 0xFFFFFF : (index % 3 == 1 ? 0xFFB0DC : 0xE4DDF5))
         context.fill(Path(ellipseIn: box), with: .color(color))
  context.stroke(Path(ellipseIn: box), with: .color(Color(hex: 0xF0148C).opacity(0.45)), lineWidth: 0.7)
     }
     let inset = stone / 2, step = (size.width - stone) / CGFloat(count - 1)
            for index in 0..<count {
         let along = inset + CGFloat(index) * step
  draw(along, inset, index)
         draw(along, size.height - inset, index + 1)
  draw(inset, along, index)
  draw(size.width - inset, along, index + 1)
     }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct BowEmblem: View {
    let size: CGFloat

    var body: some View {
        ZStack {
     ShinyDisc(size: size * 0.82).offset(y: size * 0.08)
     SatinBow(width: size * 0.7).offset(y: -size * 0.24)
     SparkleShape().fill(.white).frame(width: size * 0.26, height: size * 0.26)
  .offset(x: size * 0.32, y: size * 0.3)
 }
        .frame(width: size, height: size)
    }
}

#Preview {
    VStack {
 PopStarStage(url: PreviewData.tracks.first?.artworkURL, size: 320, isPlaying: true)
        BowEmblem(size: 90)
    }
    .meloEnvironment(AppEnvironment.preview())
}
