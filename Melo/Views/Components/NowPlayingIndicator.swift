import SwiftUI

/// Three dancing marks of the theme, on the row of the track currently playing.
struct NowPlayingIndicator: View {
    var isAnimating: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.05, paused: !isAnimating || reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
     HStack(spacing: 2) {
  ForEach(0..<3, id: \.self) { index in
      ThemeMark()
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
