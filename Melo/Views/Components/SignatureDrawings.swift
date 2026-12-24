import SwiftUI

// Shapes and drawings shared by the scenes and the backgrounds of the signature themes.

/// Star with many sharp points.
struct SpikeBurst: Shape {
    var points = 20
    /// Radius of the hollows, as a part of the points.
    var inner: CGFloat = 0.7

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        for index in 0..<(points * 2) {
            let angle = Double(index) / Double(points * 2) * 2 * Double.pi
            // Uneven points look hand-drawn.
            let length: CGFloat = index.isMultiple(of: 2) ? (index.isMultiple(of: 4) ? 1 : 0.86) : inner
            let x = center.x + CGFloat(sin(angle)) * rect.width / 2 * length
            let y = center.y - CGFloat(cos(angle)) * rect.height / 2 * length
            if index == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        path.closeSubpath()
        return path
    }
}

/// Pointed gothic window.
struct GothicArch: Shape {
    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }
        var path = Path()
        path.move(to: point(0, 1))
        path.addLine(to: point(0, 0.45))
        path.addQuadCurve(to: point(0.5, 0), control: point(0.04, 0.14))
        path.addQuadCurve(to: point(1, 0.45), control: point(0.96, 0.14))
        path.addLine(to: point(1, 1))
        path.closeSubpath()
        return path
    }
}

struct AcidSmiley: View {
    let size: CGFloat
    let color: Color

    var body: some View {
        Canvas { context, canvas in
            let side = canvas.width
            let ink = GraphicsContext.Shading.color(.black)
            let face = CGRect(x: 0, y: 0, width: side, height: side).insetBy(dx: side * 0.04, dy: side * 0.04)
            context.fill(Path(ellipseIn: face), with: .color(color))
            context.stroke(Path(ellipseIn: face), with: ink, lineWidth: side * 0.05)
            for x in [CGFloat(0.36), CGFloat(0.64)] {
                let eye = CGRect(x: (x - 0.05) * side, y: side * 0.26, width: side * 0.1, height: side * 0.22)
                context.fill(Path(ellipseIn: eye), with: ink)
            }
            var smile = Path()
            smile.move(to: CGPoint(x: side * 0.22, y: side * 0.56))
            smile.addQuadCurve(to: CGPoint(x: side * 0.78, y: side * 0.56), control: CGPoint(x: side * 0.5, y: side * 1.02))
            context.stroke(smile, with: ink, style: StrokeStyle(lineWidth: side * 0.06, lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

enum SignatureDraw {
    /// Acid: liquid rings around the middle.
    static func rings(in context: GraphicsContext, size: CGSize, color: Color, time: Double) {
        let step = size.width * 0.085
        let count = Int(hypot(size.width, size.height) / 2 / step) + 1
        for ring in 1...count {
            var path = Path()
            for index in 0..<72 {
                let angle = Double(index) / 72 * 2 * Double.pi
                let first = 0.08 * sin(angle * 3 + Double(ring) * 0.55 + time * 0.6)
                let second = 0.05 * sin(angle * 5 - Double(ring) * 0.4 - time * 0.4)
                let radius = CGFloat(ring) * step * CGFloat(1 + first + second)
                let point = CGPoint(x: size.width / 2 + radius * CGFloat(cos(angle)),
                                    y: size.height / 2 + radius * CGFloat(sin(angle)))
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
            context.stroke(path, with: .color(color), lineWidth: step * 0.36)
        }
    }

    /// Drift: car lights photographed with a long exposure.
    static func trails(in context: GraphicsContext, size: CGSize, first: Color, second: Color, time: Double) {
        let end = CGPoint(x: size.width * 0.8, y: size.height * 0.4)
        for index in 0..<16 {
            let part = CGFloat(index) / 15
            var path = Path()
            path.move(to: CGPoint(x: -20, y: size.height * (0.52 + 0.5 * part)))
            path.addQuadCurve(to: end, control: CGPoint(x: size.width * 0.55, y: size.height * (0.55 + 0.42 * part)))
            let color: Color = index % 5 == 0 ? .white : (index.isMultiple(of: 2) ? second : first)
            let speed = 70 + Double((index * 37) % 60)
            let phase = (time * speed).truncatingRemainder(dividingBy: Double(size.width) * 0.8)
            let style = StrokeStyle(lineWidth: size.width * 0.005 * CGFloat(1 + index % 3), lineCap: .round,
                                    dash: [size.width * 0.62, size.width * 0.18], dashPhase: -CGFloat(phase))
            context.stroke(path, with: .color(color.opacity(0.75)), style: style)
        }
    }

    /// Warehouse: fan of lasers coming from the ceiling. They sway slowly and never flash.
    static func lasers(in context: GraphicsContext, size: CGSize, color: Color, time: Double) {
        let origin = CGPoint(x: size.width / 2, y: -size.height * 0.03)
        let length = hypot(size.width, size.height)
        for index in 0..<11 {
            let sway = 0.05 * sin(time * 0.4 + Double(index))
            let angle = Double.pi * (0.08 + 0.84 * Double(index) / 10) + sway
            func point(_ shift: Double) -> CGPoint {
                CGPoint(x: origin.x + length * CGFloat(cos(angle + shift)),
                        y: origin.y + length * CGFloat(sin(angle + shift)))
            }
            var beam = Path()
            beam.move(to: origin)
            beam.addLine(to: point(-0.012))
            beam.addLine(to: point(0.012))
            beam.closeSubpath()
            context.fill(beam, with: .linearGradient(Gradient(colors: [color.opacity(0.85), color.opacity(0.12)]),
                                                     startPoint: origin, endPoint: point(0)))
        }
    }

    /// Black and yellow safety tape.
    static func hazard(in context: GraphicsContext, size: CGSize, color: Color) {
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(color))
        let step = max(size.height * 1.5, 4)
        var stripes = Path()
        for x in stride(from: -size.height, to: size.width + size.height, by: step) {
            stripes.move(to: CGPoint(x: x, y: size.height))
            stripes.addLine(to: CGPoint(x: x + size.height, y: 0))
            stripes.addLine(to: CGPoint(x: x + size.height + step / 2, y: 0))
            stripes.addLine(to: CGPoint(x: x + step / 2, y: size.height))
            stripes.closeSubpath()
        }
        context.fill(stripes, with: .color(.black))
    }

    /// Vaporwave: sun cut into slices.
    static func sun(in context: GraphicsContext, box: CGRect, top: Color, bottom: Color) {
        var layer = context
        layer.clip(to: Path(ellipseIn: box))
        var slices = Path(CGRect(x: box.minX, y: box.minY, width: box.width, height: box.height / 2))
        let step = box.height / 14
        for index in 0..<7 {
            let y = box.midY + CGFloat(index) * step + step * 0.22
            slices.addRect(CGRect(x: box.minX, y: y, width: box.width, height: step * (0.78 - CGFloat(index) * 0.09)))
        }
        layer.fill(slices, with: .linearGradient(Gradient(colors: [top, bottom]),
                                                 startPoint: CGPoint(x: box.midX, y: box.minY),
                                                 endPoint: CGPoint(x: box.midX, y: box.maxY)))
    }

    /// Vaporwave: grid moving towards the viewer.
    static func floor(in context: GraphicsContext, size: CGSize, horizon: CGFloat, color: Color, time: Double) {
        let top = size.height * horizon
        let depth = size.height - top
        var lines = Path()
        for index in -12...12 {
            lines.move(to: CGPoint(x: size.width / 2 + CGFloat(index) * size.width * 0.03, y: top))
            lines.addLine(to: CGPoint(x: size.width / 2 + CGFloat(index) * size.width * 0.22, y: size.height))
        }
        let shift = (time * 0.35).truncatingRemainder(dividingBy: 1)
        for index in 0..<10 {
            let part = CGFloat((Double(index) + shift) / 10)
            let y = top + depth * part * part
            lines.move(to: CGPoint(x: 0, y: y))
            lines.addLine(to: CGPoint(x: size.width, y: y))
        }
        var layer = context
        layer.clip(to: Path(CGRect(x: 0, y: top, width: size.width, height: depth)))
        layer.stroke(lines, with: .color(color), lineWidth: max(1, size.width * 0.004))
    }

    /// Metal: embers rising from the bottom.
    static func embers(in context: GraphicsContext, size: CGSize, color: Color, time: Double, count: Int = 46) {
        let height = Double(size.height)
        for index in 0..<count {
            let start = Double((index * 37) % 89) / 88 * height
            let speed = height * (0.05 + Double((index * 29) % 50) / 600)
            let travelled = (start + time * speed).truncatingRemainder(dividingBy: height)
            let y = CGFloat(height - travelled)
            let across = CGFloat((index * 61) % 103) / 102 * size.width
            let x = across + CGFloat(sin(time * 0.8 + Double(index))) * size.width * 0.02
            let side = max(1, size.width * 0.004 * CGFloat(1 + index % 4))
            let life = 1 - travelled / height
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: side, height: side)), with: .color(color.opacity(life)))
        }
    }

    /// Glitch: torn pieces of the picture.
    static func tears(in context: GraphicsContext, size: CGSize, first: Color, second: Color) {
        for index in 0..<16 {
            let y = CGFloat((index * 47) % 97) / 96 * size.height
            let x = CGFloat((index * 73) % 101) / 100 * size.width
            let width = size.width * (0.06 + CGFloat((index * 19) % 23) / 100)
            let height = size.width * (0.006 + CGFloat(index % 4) * 0.005)
            let color = index.isMultiple(of: 3) ? first : second
            context.fill(Path(CGRect(x: x - width / 2, y: y, width: width, height: height)), with: .color(color))
        }
    }

    /// Manga: ink lines pointing at the middle.
    static func speedLines(in context: GraphicsContext, size: CGSize, color: Color, hole: CGFloat) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let far = hypot(size.width, size.height) / 2 * 1.05
        let near = min(size.width, size.height) / 2 * hole
        var lines = Path()
        for index in 0..<96 {
            let angle = Double(index) / 96 * 2 * Double.pi + 0.02 * sin(Double(index) * 7)
            let half = 0.006 + Double((index * 31) % 11) / 700
            let start = near * (1 + CGFloat((index * 37) % 29) / 60)
            func point(_ radius: CGFloat, _ direction: Double) -> CGPoint {
                CGPoint(x: center.x + radius * CGFloat(cos(direction)), y: center.y + radius * CGFloat(sin(direction)))
            }
            lines.move(to: point(start, angle))
            lines.addLine(to: point(far, angle - half))
            lines.addLine(to: point(far, angle + half))
            lines.closeSubpath()
        }
        context.fill(lines, with: .color(color))
    }

    /// Jazz: bars of different heights hanging from the top, like piano keys.
    static func keys(in context: GraphicsContext, size: CGSize, colors: [Color]) {
        guard !colors.isEmpty else { return }
        let heights: [CGFloat] = [0.62, 0.38, 0.8, 0.5, 0.94, 0.44, 0.7, 0.56]
        let step = size.width / CGFloat(heights.count)
        for (index, height) in heights.enumerated() {
            let bar = CGRect(x: CGFloat(index) * step + step * 0.08, y: 0, width: step * 0.84, height: size.height * height)
            context.fill(Path(bar), with: .color(colors[index % colors.count]))
        }
    }

    /// Cathedral: rose window, seen from the front.
    static func rose(in context: GraphicsContext, size: CGSize, lead: Color, glass: [Color]) {
        guard !glass.isEmpty else { return }
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = min(size.width, size.height) / 2
        for ring in 0..<4 {
            let count = 24 - ring * 4
            let outer = radius * (0.98 - CGFloat(ring) * 0.21)
            let inner = outer - radius * 0.18
            for piece in 0..<count {
                let start = Angle.degrees(Double(piece) * 360 / Double(count) + 1.2)
                let end = Angle.degrees(Double(piece + 1) * 360 / Double(count) - 1.2)
                var path = Path()
                path.addArc(center: center, radius: outer, startAngle: start, endAngle: end, clockwise: false)
                path.addArc(center: center, radius: inner, startAngle: end, endAngle: start, clockwise: true)
                path.closeSubpath()
                let color = glass[(piece + ring * 2) % glass.count]
                context.fill(path, with: .color(color.opacity(0.55 + Double((piece * 7 + ring) % 5) * 0.1)))
                context.stroke(path, with: .color(lead), lineWidth: max(0.5, radius * 0.008))
            }
        }
    }

    /// Woodblock: overlapping waves (seigaiha) below `top`.
    static func waves(in context: GraphicsContext, size: CGSize, top: CGFloat, ink: Color, paper: Color) {
        let radius = size.width / 9
        let rows = Int((size.height * (1 - top)) / (radius * 0.5)) + 2
        for row in 0..<rows {
            let y = size.height * top + radius + CGFloat(row) * radius * 0.5
            for column in -1...6 {
                let x = CGFloat(column) * radius * 2 + (row.isMultiple(of: 2) ? 0 : radius)
                for ring in 0..<4 {
                    let side = radius * (1 - CGFloat(ring) * 0.24)
                    let circle = Path(ellipseIn: CGRect(x: x - side, y: y - side, width: side * 2, height: side * 2))
                    context.fill(circle, with: .color(ring.isMultiple(of: 2) ? ink : paper))
                }
            }
        }
    }
}
