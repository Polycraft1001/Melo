import Combine
import SwiftUI

/// Gives the time to a background that moves slowly. Time is 0 (still drawing) with Reduce Motion,
/// in Low Power Mode, or when the user switched it off.
struct MovingBackdrop<Content: View>: View {
    var framesPerSecond = 20.0
    @ViewBuilder let content: (TimeInterval) -> Content

    @AppStorage(MovingBackdropSetting.key) private var isEnabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var isVisible = true

    var body: some View {
        let isStill = !isEnabled || reduceMotion || isLowPower
        TimelineView(.animation(minimumInterval: 1 / framesPerSecond, paused: isStill || !isVisible)) { timeline in
            content(isStill ? 0 : timeline.date.timeIntervalSinceReferenceDate)
        }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)
            .receive(on: DispatchQueue.main)) { _ in
            isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }
}

enum MovingBackdropSetting {
    static let key = "appearance.movingBackdrops"
}

/// Aurora: two halos drifting slowly. Each one is blurred once, then only moved.
struct DriftingLights: View {
    var body: some View {
        let first = Palette.accentDeep, second = Palette.second
        GeometryReader { proxy in
            let width = proxy.size.width
            MovingBackdrop { time in
                ZStack {
                    Ellipse().fill(first.opacity(0.32))
                        .frame(width: width * 1.1, height: 230)
                        .rotationEffect(.degrees(-22))
                        .blur(radius: 70)
                        .position(x: width * 0.25, y: 90)
                        .offset(x: 60 * sin(time * 0.21), y: 45 * sin(time * 0.16))
                    Ellipse().fill(second.opacity(0.34))
                        .frame(width: width, height: 260)
                        .rotationEffect(.degrees(18))
                        .blur(radius: 70)
                        .position(x: width * 0.9, y: 250)
                        .offset(x: -70 * sin(time * 0.17), y: 60 * sin(time * 0.23))
                }
            }
        }
    }
}
