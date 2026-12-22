import SwiftUI

/// Ring of seeds around the cover: played seeds take the flesh color.
/// Drag around the ring to seek.
struct MelonRing: View {
    let size: CGFloat

    @Environment(PlayerViewModel.self) private var player
    @State private var dragFraction: Double?

    private static let seedCount = 60
    /// Share of the diameter left free for the cover.
    static let coverRatio: CGFloat = 0.78

    var body: some View {
        // Read here, not in the Canvas closure, so that changes are observed.
        let progress = Double(player.progress)
        let isDragging = dragFraction != nil
        Canvas { context, canvas in
     let center = CGPoint(x: canvas.width / 2, y: canvas.height / 2)
     let seedHeight = canvas.width * (isDragging ? 0.066 : 0.054)
     let seedWidth = canvas.width * 0.022
            let radius = canvas.width * 0.45
     let seed = SeedShape().path(in: CGRect(x: -seedWidth / 2, y: -radius - seedHeight / 2,
  width: seedWidth, height: seedHeight))
     for index in 0..<Self.seedCount {
  let fraction = Double(index) / Double(Self.seedCount)
  let transform = CGAffineTransform(translationX: center.x, y: center.y)
      .rotated(by: CGFloat(fraction * 2 * .pi))
         let isPlayed = fraction < progress
  context.fill(seed.applying(transform),
 with: .color(isPlayed ? Palette.accent : Color.primary.opacity(0.28)))
     }
        }
 .frame(width: size, height: size)
        .contentShape(RingShape(innerRatio: Self.coverRatio), eoFill: true)
        .gesture(seekGesture)
        .accessibilityElement()
        .accessibilityLabel(Text("Position de lecture"))
 .accessibilityValue(Text("\(player.elapsedText) sur \(DurationFormatter.string(from: player.duration))"))
 .accessibilityAdjustableAction { direction in
     player.skip(by: direction == .increment ? 10 : -10)
 }
    }

    private var seekGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
         let fraction = Self.fraction(at: value.location, size: size, previous: dragFraction)
  dragFraction = fraction
         player.beginScrubbing(at: fraction)
            }
     .onEnded { _ in
         dragFraction = nil
         player.endScrubbing()
            }
    }

    /// Clockwise position from the top, 0...1. Crossing the top never jumps
    /// from the end of the track to its beginning (or the other way round).
    static func fraction(at point: CGPoint, size: CGFloat, previous: Double?) -> Double {
 let angle = atan2(Double(point.x - size / 2), Double(size / 2 - point.y))
        let fraction = (angle < 0 ? angle + 2 * .pi : angle) / (2 * .pi)
        guard let previous else { return fraction }
 if previous > 0.75, fraction < 0.25 { return 1 }
        if previous < 0.25, fraction > 0.75 { return 0 }
        return fraction
    }
}

/// Touch area of the ring, without the cover in the middle (even-odd fill).
private struct RingShape: Shape {
    let innerRatio: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path(ellipseIn: rect)
        let inset = rect.width * (1 - innerRatio) / 2
        path.addEllipse(in: rect.insetBy(dx: inset, dy: inset))
        return path
    }
}

/// Cut melon (rind, pale edge, flesh, seeds), decorative.
struct MelonSlice: View {
    var size: CGFloat

    var body: some View {
 ZStack {
     Circle().fill(Color(hex: 0x3E8F63))
     Circle().fill(Color(hex: 0xDDEBBE)).padding(size * 0.05)
     Circle().fill(Palette.accentDeep).padding(size * 0.09)
     ForEach(0..<12, id: \.self) { index in
  SeedShape()
      .fill(Palette.onAccent.opacity(0.55))
      .frame(width: size * 0.035, height: size * 0.08)
      .offset(y: -size * 0.31)
      .rotationEffect(.degrees(Double(index) * 30))
     }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    VStack(spacing: 40) {
        MelonRing(size: 320)
 MelonSlice(size: 160)
    }
    .meloEnvironment(environment)
    .onAppear { environment.playerViewModel.play(PreviewData.tracks) }
}
