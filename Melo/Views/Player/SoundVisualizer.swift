import SwiftUI

/// Bars that follow the music, drawn like the seek bar of the current theme.
/// Flat while the sound is not measured (see `EffectAudio`).
struct SoundVisualizer: View {
    let isPlaying: Bool
    @State private var smoother = LevelSmoother()

    var body: some View {
        // Read here, not in the Canvas closure, so that changes are observed.
        let kind = Theme.skin.scrubber
        let second = Palette.second
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isPlaying)) { timeline in
            let levels = isPlaying ? smoother.levels(at: timeline.date) : LevelSmoother.silence
            Canvas { context, size in
                VisualizerArt.draw(kind, levels: levels, in: context, size: size, second: second)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Makes its content beat with the kicks.
struct KickPulse<Content: View>: View {
    let isRunning: Bool
    @ViewBuilder let content: Content
    @State private var smoother = LevelSmoother()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isRunning)) { timeline in
            content.scaleEffect(isRunning ? 1 + 0.05 * smoother.kick(at: timeline.date) : 1)
        }
    }
}

enum VisualizerArt {
    static func draw(_ kind: ThemeScrubberKind, levels: [Double], in context: GraphicsContext, size: CGSize, second: Color) {
        guard !levels.isEmpty, size.width > 0, size.height > 0 else { return }
        let step = size.width / CGFloat(levels.count)
        let tint = GraphicsContext.Shading.style(.tint)

        func height(_ level: Double) -> CGFloat { max(3, size.height * CGFloat(min(max(level, 0), 1))) }
        /// Bar standing on the bottom edge.
        func bar(_ index: Int, width: CGFloat) -> CGRect {
            let tall = height(levels[index])
            return CGRect(x: (CGFloat(index) + (1 - width) / 2) * step, y: size.height - tall,
                          width: step * width, height: tall)
        }
        /// Bar growing on both sides of the middle.
        func middleBar(_ index: Int, width: CGFloat) -> CGRect {
            bar(index, width: width).offsetBy(dx: 0, dy: -(size.height - height(levels[index])) / 2)
        }

        switch kind {
        case .line:
            for index in levels.indices {
                context.fill(Path(roundedRect: bar(index, width: 0.5), cornerRadius: step * 0.25), with: tint)
            }
        case .groove:
            // Level meter of a hi-fi amplifier, with its needle on top.
            for index in levels.indices {
                let frame = bar(index, width: 0.6)
                context.fill(Path(roundedRect: frame, cornerRadius: 2), with: tint)
                context.fill(Path(CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: 3)), with: .color(second))
            }
        case .ink:
            for index in levels.indices {
                let frame = bar(index, width: 0.8)
                context.fill(Path(frame), with: tint)
                context.stroke(Path(frame.insetBy(dx: 1, dy: 1)), with: .color(.primary), lineWidth: 2)
            }
        case .meter:
            let rows = 8
            let row = size.height / CGFloat(rows)
            for index in levels.indices {
                for cell in 0..<rows {
                    let isOn = cell == 0 || Double(cell) < levels[index] * Double(rows)
                    let frame = CGRect(x: CGFloat(index) * step + 1.5, y: size.height - CGFloat(cell + 1) * row + 1,
                                       width: max(step - 3, 1), height: max(row - 2, 1))
                    let color: GraphicsContext.Shading = cell >= rows - 2 ? .color(second) : tint
                    context.fill(Path(frame), with: isOn ? color : .color(.primary.opacity(0.12)))
                }
            }
        case .wave:
            context.fill(wave(levels, step: step, size: size), with: tint)
        case .halftone:
            // Printed dots, smaller towards the top.
            let rows = 5
            let row = size.height / CGFloat(rows)
            let largest = min(step, row)
            for index in levels.indices {
                var dots = Path()
                for line in 0..<rows {
                    let part = levels[index] * Double(rows) - Double(line)
                    let diameter = largest * CGFloat(min(max(part, line == 0 ? 0.25 : 0), 1))
                    guard diameter > 0.8 else { continue }
                    dots.addEllipse(in: CGRect(x: (CGFloat(index) + 0.5) * step - diameter / 2,
                                               y: size.height - (CGFloat(line) + 0.5) * row - diameter / 2,
                                               width: diameter, height: diameter))
                }
                context.fill(dots, with: tint)
            }
        case .gloss:
            for index in levels.indices {
                let frame = middleBar(index, width: 0.65)
                context.fill(Path(roundedRect: frame, cornerRadius: frame.width / 2), with: tint)
                let shine = CGRect(x: frame.minX + 3, y: frame.minY + 4, width: 2, height: max(0, frame.height * 0.4 - 4))
                context.fill(Path(roundedRect: shine, cornerRadius: 1), with: .color(.white.opacity(0.65)))
            }
        case .lights:
            let largest = min(step * 1.3, size.height)
            for index in levels.indices {
                let side = max(4, largest * CGFloat(min(max(levels[index], 0), 1)))
                let light = CGRect(x: (CGFloat(index) + 0.5) * step - side / 2, y: (size.height - side) / 2,
                                   width: side, height: side)
                context.fill(Path(ellipseIn: light), with: index % 2 == 0 ? tint : .color(second))
            }
        case .tape:
            for index in levels.indices { context.fill(Path(middleBar(index, width: 0.3)), with: tint) }
        }
    }

    /// Smooth shape, symmetrical around the middle.
    private static func wave(_ levels: [Double], step: CGFloat, size: CGSize) -> Path {
        let middle = size.height / 2
        func points(_ side: CGFloat) -> [CGPoint] {
            let tops = levels.enumerated().map { index, level in
                CGPoint(x: (CGFloat(index) + 0.5) * step, y: middle + side * max(1.5, middle * CGFloat(min(max(level, 0), 1))))
            }
            return [CGPoint(x: 0, y: middle + side)] + tops + [CGPoint(x: size.width, y: middle + side)]
        }
        func addCurve(through points: [CGPoint], to path: inout Path) {
            for (point, next) in zip(points, points.dropFirst()) {
                path.addQuadCurve(to: CGPoint(x: (point.x + next.x) / 2, y: (point.y + next.y) / 2), control: point)
            }
            if let last = points.last { path.addLine(to: last) }
        }
        let top = points(-1)
        let bottom = Array(points(1).reversed())
        var path = Path()
        path.move(to: top[0])
        addCurve(through: top, to: &path)
        path.addLine(to: bottom[0])
        addCurve(through: bottom, to: &path)
        path.closeSubpath()
        return path
    }
}

#Preview {
    SoundVisualizer(isPlaying: true)
        .frame(height: 40)
        .padding()
        .meloEnvironment(AppEnvironment.preview())
}
