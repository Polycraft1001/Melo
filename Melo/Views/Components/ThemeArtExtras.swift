import SwiftUI

// Backgrounds and emblems of the Hardtekk, White Girl Music, Disco and Lo-fi themes.

/// Hardtekk: steel mesh under a strip of warning stripes.
struct SteelBackdrop: View {
    var body: some View {
 let line = Palette.textSecondary, stripe = Palette.accentDeep
        ZStack(alignment: .topTrailing) {
     Canvas { context, size in
  var mesh = Path()
  for x in stride(from: -size.height, to: size.width, by: 22) {
      mesh.move(to: CGPoint(x: x, y: 0))
      mesh.addLine(to: CGPoint(x: x + size.height, y: size.height))
      mesh.move(to: CGPoint(x: x + size.height, y: 0))
      mesh.addLine(to: CGPoint(x: x, y: size.height))
  }
         context.stroke(mesh, with: .color(line.opacity(0.07)), lineWidth: 1)
     }
     HazardStripes(width: 18).fill(stripe.opacity(0.22)).frame(height: 54).clipped()
        }
    }
}

/// White Girl Music: soft pink light with scattered hearts and sparkles.
struct GlitterBackdrop: View {
    var body: some View {
        let pink = Palette.accentDeep, latte = Palette.second
        ZStack {
     LinearGradient(colors: [pink.opacity(0.35), .clear], startPoint: .top, endPoint: .center)
     Canvas { context, size in
         for index in 0..<34 {
      // Fixed scatter: the pattern never jumps between two redraws.
      let x = CGFloat((index * 73) % 101) / 100 * size.width
      let y = CGFloat((index * 47) % 97) / 96 * size.height
      let side = CGFloat(6 + (index * 5) % 11)
      let box = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
      if index.isMultiple(of: 3) {
   context.fill(HeartShape().path(in: box), with: .color(pink.opacity(0.3)))
      } else {
          context.fill(SparkleShape().path(in: box), with: .color(latte.opacity(0.26)))
      }
         }
     }
        }
    }
}

/// Four-pointed star.
struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
 path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.midY), control: center)
 path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY), control: center)
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.midY), control: center)
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY), control: center)
        path.closeSubpath()
        return path
    }
}

/// Disco: reflections of the mirror ball, spreading from the top.
struct DanceFloorBackdrop: View {
    var body: some View {
 let gold = Palette.accentDeep, pink = Palette.second
        Canvas { context, size in
     let origin = CGPoint(x: size.width / 2, y: -60)
     for ring in 1..<13 {
         let radius = CGFloat(ring) * 74
         let count = 7 + ring * 2
         for index in 0..<count {
      let angle = Double.pi * (Double(index) + (ring.isMultiple(of: 2) ? 0.5 : 0)) / Double(count)
      let x = origin.x + radius * CGFloat(cos(angle)), y = origin.y + radius * CGFloat(sin(angle))
      let side = 6 + CGFloat(ring) * 1.3
      var spot = context
      spot.translateBy(x: x, y: y)
      spot.rotate(by: .radians(angle))
      let box = CGRect(x: -side / 2, y: -side / 3, width: side, height: side * 0.66)
      spot.fill(Path(roundedRect: box, cornerRadius: 2),
  with: .color(((index + ring).isMultiple(of: 3) ? pink : gold).opacity(0.17)))
         }
     }
        }
    }
}

/// Lo-fi: rain on the window, with a warm lamp in the corner.
struct RainBackdrop: View {
    var body: some View {
 let rain = Palette.accent, lamp = Palette.second
        ZStack {
     RadialGradient(colors: [lamp.opacity(0.24), .clear], center: .topTrailing, startRadius: 0, endRadius: 340)
     Canvas { context, size in
         for index in 0..<70 {
      let x = CGFloat((index * 61) % 103) / 102 * size.width
      let y = CGFloat((index * 37) % 89) / 88 * size.height
      let length = CGFloat(12 + (index * 7) % 26)
      var drop = Path()
      drop.move(to: CGPoint(x: x, y: y))
      drop.addLine(to: CGPoint(x: x - length * 0.18, y: y + length))
      context.stroke(drop, with: .color(rain.opacity(0.13)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
  }
     }
        }
    }
}

// MARK: - Emblems

struct SpeakerEmblem: View {
    let colors: ThemeColors
    let size: CGFloat

    var body: some View {
 ZStack {
     RoundedRectangle(cornerRadius: size * 0.06).fill(Color(hex: 0x2B312B))
     RoundedRectangle(cornerRadius: size * 0.06).strokeBorder(colors.fill, lineWidth: size * 0.04)
     Circle().fill(.black).padding(size * 0.13)
     Circle().strokeBorder(colors.fill, lineWidth: size * 0.05).padding(size * 0.2)
     Circle().fill(colors.second).padding(size * 0.37)
 }
        .frame(width: size * 0.92, height: size * 0.92)
    }
}

struct HeartEmblem: View {
    let colors: ThemeColors
    let size: CGFloat

    var body: some View {
 ZStack {
     HeartShape()
         .fill(LinearGradient(colors: [colors.fill, Color(hex: 0xFF5C9E)], startPoint: .top, endPoint: .bottom))
         .frame(width: size * 0.82, height: size * 0.78)
     SparkleShape().fill(.white)
  .frame(width: size * 0.26, height: size * 0.26)
  .offset(x: -size * 0.14, y: -size * 0.12)
     SparkleShape().fill(colors.second)
         .frame(width: size * 0.3, height: size * 0.3)
         .offset(x: size * 0.36, y: -size * 0.34)
        }
    }
}

struct MirrorBallEmblem: View {
    let colors: ThemeColors
    let size: CGFloat

    var body: some View {
        ZStack {
     Rectangle().fill(colors.fill).frame(width: size * 0.03, height: size * 0.2).offset(y: -size * 0.42)
     Canvas { context, canvas in
  let step = canvas.width / 7
         for row in 0..<7 {
      for column in 0..<7 {
          let shine = (row * 5 + column * 3) % 7
   let tile = CGRect(x: CGFloat(column) * step, y: CGFloat(row) * step, width: step - 1, height: step - 1)
   let color: Color = shine == 0 ? .white : (shine == 3 ? colors.second : colors.fill)
   context.fill(Path(tile), with: .color(color.opacity(1 - Double(row + column) * 0.05)))
      }
  }
     }
     .frame(width: size * 0.78, height: size * 0.78)
     .background(colors.background)
     .clipShape(Circle())
     .offset(y: size * 0.07)
 }
    }
}

struct CassetteEmblem: View {
    let colors: ThemeColors
    let size: CGFloat

    var body: some View {
        ZStack {
     RoundedRectangle(cornerRadius: size * 0.09).fill(colors.fill)
     RoundedRectangle(cornerRadius: size * 0.05).fill(Color(hex: 0xFAF7EC))
         .padding(.horizontal, size * 0.09).padding(.top, size * 0.08).padding(.bottom, size * 0.16)
     Rectangle().fill(colors.second).frame(width: size * 0.78, height: size * 0.06).offset(y: -size * 0.16)
     HStack(spacing: size * 0.18) {
  ForEach(0..<2, id: \.self) { _ in
      Circle().fill(.white).frame(width: size * 0.1, height: size * 0.1)
   .padding(size * 0.04)
   .background(Circle().fill(Color(hex: 0x2C3732)))
         }
     }
     .offset(y: size * 0.03)
        }
 .frame(width: size * 0.96, height: size * 0.64)
    }
}

#Preview {
    HStack {
        ForEach([AppSkin.hardtekk, .whitegirl, .disco, .lofi]) { ThemeEmblem(skin: $0, size: 72) }
    }
    .padding()
}
