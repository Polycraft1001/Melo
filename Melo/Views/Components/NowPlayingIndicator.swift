import SwiftUI

/// Small animated bars shown on the row of the track currently playing.
struct NowPlayingIndicator: View {
    var isAnimating: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
 TimelineView(.animation(minimumInterval: 0.12, paused: !isAnimating || reduceMotion)) { context in
     let time = context.date.timeIntervalSinceReferenceDate
     HStack(alignment: .bottom, spacing: 2) {
  ForEach(0..<3, id: \.self) { index in
      Capsule()
   .frame(width: 3, height: barHeight(index, time))
  }
     }
     .frame(width: 15, height: 14, alignment: .bottom)
 }
 .foregroundStyle(.tint)
        .accessibilityHidden(true)
    }

    private func barHeight(_ index: Int, _ time: TimeInterval) -> CGFloat {
 guard isAnimating, !reduceMotion else { return [6, 10, 7][index] }
 let phase = time * [5.1, 6.7, 4.3][index]
        return 4 + 10 * (0.5 + 0.5 * sin(phase))
    }
}
