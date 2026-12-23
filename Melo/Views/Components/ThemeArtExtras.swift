import SwiftUI

// Backgrounds and emblems of the Disco and Lo-fi themes.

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
