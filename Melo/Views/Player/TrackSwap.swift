import SwiftUI

/// Change of track in the full player: records are swapped, cassettes ejected, screens glitch.
struct TrackSwapEffect: ViewModifier, Animatable {
    let stage: ThemeStageKind
    /// 1: on the right, -1: on the left.
    let side: Double
    /// 0: in place, 1: gone.
    var amount: Double

    var animatableData: Double {
        get { amount }
        set { amount = newValue }
    }

    func body(content: Content) -> some View {
        let isGlitch = stage == .screen || stage == .glitch
        let isTape = stage == .cassette
        let isRound = stage == .turntable || stage == .disc || stage == .mirrorBall
        // The spring may go a little under 0.
        let part = min(max(amount, 0), 1)
        let slide = side * amount * 420
        let jitter = sin(part * 47) * 22 * part
        content
            .hueRotation(.degrees(isGlitch ? sin(part * 31) * 120 * part : 0))
            .scaleEffect(x: 1, y: isGlitch ? 1 - 0.5 * part : 1)
            .rotationEffect(.degrees(isRound ? side * amount * 140 : (isTape ? side * amount * 8 : 0)))
            .offset(x: isGlitch ? jitter : (isTape ? 0 : slide), y: isTape ? side * amount * 420 : 0)
            .opacity(isGlitch ? 1 - part : 1 - part * part)
    }
}

extension AnyTransition {
    static func trackSwap(_ stage: ThemeStageKind, forward: Bool) -> AnyTransition {
        func effect(side: Double) -> AnyTransition {
            .modifier(active: TrackSwapEffect(stage: stage, side: side, amount: 1),
                      identity: TrackSwapEffect(stage: stage, side: side, amount: 0))
        }
        return .asymmetric(insertion: effect(side: forward ? 1 : -1), removal: effect(side: forward ? -1 : 1))
    }
}
