import SwiftUI

/// Stronger than `KickPulse`: its content grows and shakes with each kick.
struct KickPunch<Content: View>: View {
    let isRunning: Bool
    var strength = 0.14
    /// Largest movement, in points.
    var shake: CGFloat = 3
    @ViewBuilder let content: Content
    @State private var smoother = LevelSmoother()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isRunning)) { timeline in
            let kick = isRunning ? smoother.kick(at: timeline.date) : 0
            let time = timeline.date.timeIntervalSinceReferenceDate
            content
                .scaleEffect(1 + strength * kick)
                .offset(x: shake * CGFloat(kick * sin(time * 71)), y: shake * CGFloat(kick * sin(time * 53)))
        }
    }
}

/// Finds the drops: the bass becomes much louder than in the last seconds.
/// Bursts are far apart and fade slowly, because fast flashes can trigger seizures.
struct DropDetector {
    static let rest: TimeInterval = 8
    static let burstLength: TimeInterval = 1.6
    private static let threshold = 0.22

    private var recent = 0.0
    private var usual = 0.0
    private var updatedAt: Date?
    private var droppedAt: Date?

    init() {}

    /// 1 at the drop, then down to 0. `bass` is between 0 and 1.
    mutating func burst(bass: Double, at date: Date) -> Double {
        let elapsed = updatedAt.map { min(max(date.timeIntervalSince($0), 0), 0.1) } ?? 0
        updatedAt = date
        recent += (bass - recent) * min(elapsed * 6, 1)
        usual += (bass - usual) * min(elapsed * 0.4, 1)
        let isRested = droppedAt.map { date.timeIntervalSince($0) >= Self.rest } ?? true
        if isRested, recent - usual > Self.threshold { droppedAt = date }
        guard let droppedAt else { return 0 }
        return min(max(1 - date.timeIntervalSince(droppedAt) / Self.burstLength, 0), 1)
    }
}

/// What the rave mode draws at a given moment.
final class RaveMotion {
    struct Frame {
        var levels = LevelSmoother.silence
        var kick = 0.0
        var burst = 0.0
    }

    private let smoother: LevelSmoother
    private var detector = DropDetector()

    init(source: SoundLevels = .shared) { smoother = LevelSmoother(source: source) }

    func frame(at date: Date) -> Frame {
        let levels = smoother.levels(at: date)
        let bass = levels.prefix(4).reduce(0, +) / 4
        return Frame(levels: levels, kick: smoother.kick(at: date), burst: detector.burst(bass: bass, at: date))
    }
}
