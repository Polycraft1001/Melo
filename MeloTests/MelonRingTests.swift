import CoreGraphics
import Testing
@testable import Melo

@MainActor
struct MelonRingTests {
    private func fraction(_ x: CGFloat, _ y: CGFloat, previous: Double? = nil) -> Double {
        MelonRing.fraction(at: CGPoint(x: x, y: y), size: 200, previous: previous)
    }

    @Test func positionsGoClockwiseFromTheTop() {
 #expect(abs(fraction(100, 0) - 0) < 0.001)
        #expect(abs(fraction(200, 100) - 0.25) < 0.001)
        #expect(abs(fraction(100, 200) - 0.5) < 0.001)
        #expect(abs(fraction(0, 100) - 0.75) < 0.001)
    }

    @Test func crossingTheTopStopsAtTheEnds() {
        #expect(fraction(110, 0, previous: 0.98) == 1)
        #expect(fraction(90, 0, previous: 0.02) == 0)
    }
}
