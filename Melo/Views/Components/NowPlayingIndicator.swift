import SwiftUI

/// Melon seed: pointed at the top, round at the bottom. Signature shape of the app.
struct SeedShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let top = CGPoint(x: rect.midX, y: rect.minY)
        let bottom = CGPoint(x: rect.midX, y: rect.maxY)
        path.move(to: top)
        path.addCurve(to: bottom,
        control1: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.35),
        control2: CGPoint(x: rect.maxX + rect.width * 0.2, y: rect.maxY))
        path.addCurve(to: top,
 control1: CGPoint(x: rect.minX - rect.width * 0.2, y: rect.maxY),
        control2: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.35))
        path.closeSubpath()
 return path
    }
}

/// Three dancing seeds shown on the row of the track currently playing.
struct NowPlayingIndicator: View {
    var isAnimating: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.05, paused: !isAnimating || reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
     HStack(spacing: 2) {
  ForEach(0..<3, id: \.self) { index in
      SeedShape()
          .frame(width: 5, height: 10)
          .offset(y: offset(index, time))
         }
     }
            .frame(width: 19, height: 16)
        }
 .foregroundStyle(.tint)
        .accessibilityHidden(true)
    }

    private func offset(_ index: Int, _ time: TimeInterval) -> CGFloat {
        guard isAnimating, !reduceMotion else { return 0 }
        return 3 * sin(time * 6 - Double(index) * 0.9)
    }
}
