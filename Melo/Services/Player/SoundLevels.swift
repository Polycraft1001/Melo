import Foundation
import os

/// Loudness of 16 bands, from the bass to the treble. Runs on the audio thread:
/// everything is stored in place, nothing is allocated.
struct BandMeter: Sendable {
    static let count = 16
    static let lowest = 40.0
    static let highest = 14_000.0
    /// Each band stops about where the next one starts.
    private static let quality = 2.5

    private var b0 = SIMD16<Float>(repeating: 0)
    private var a1 = SIMD16<Float>(repeating: 0)
    private var a2 = SIMD16<Float>(repeating: 0)
    private var z1 = SIMD16<Float>(repeating: 0)
    private var z2 = SIMD16<Float>(repeating: 0)
    private var sum = SIMD16<Float>(repeating: 0)
    private var samples: Float = 0

    static func frequency(of band: Int) -> Double {
        lowest * pow(highest / lowest, Double(band) / Double(count - 1))
    }

    /// Band-pass filters ("Audio EQ Cookbook", Robert Bristow-Johnson).
    init(sampleRate: Double) {
        for band in 0..<Self.count {
            let frequency = min(Self.frequency(of: band), sampleRate * 0.45)
            let omega = 2 * Double.pi * frequency / sampleRate
            let alpha = sin(omega) / (2 * Self.quality)
            b0[band] = Float(alpha / (1 + alpha))
            a1[band] = Float(-2 * cos(omega) / (1 + alpha))
            a2[band] = Float((1 - alpha) / (1 + alpha))
        }
    }

    mutating func add(_ sample: Float) {
        let input: SIMD16<Float> = b0 * sample
        let output: SIMD16<Float> = input + z1
        z1 = z2 - a1 * output
        z2 = -(input + a2 * output)
        sum += output * output
        samples += 1
    }

    /// Mean power of each band since the last call.
    mutating func takePower() -> SIMD16<Float> {
        let power: SIMD16<Float> = sum / max(samples, 1)
        sum = SIMD16<Float>(repeating: 0)
        samples = 0
        return power
    }
}

/// Values written by the audio thread, read by the visualizer.
final class SoundLevels: Sendable {
    static let shared = SoundLevels()
    private let state = OSAllocatedUnfairLock(initialState: (power: SIMD16<Float>(repeating: 0), version: 0))

    /// Skipped when the visualizer is reading: the audio thread must never wait.
    func publish(_ power: SIMD16<Float>) {
        _ = state.withLockIfAvailable { $0 = (power, $0.version &+ 1) }
    }

    var latest: (power: SIMD16<Float>, version: Int) { state.withLock { $0 } }
}

/// Turns the measures into smooth movements: up at once, down gently.
final class LevelSmoother {
    static let silence = [Double](repeating: 0, count: BandMeter.count)
    /// Without a new measure for this long, the sound is not measured any more (stream without effects).
    static let timeout: TimeInterval = 0.3
    /// Part of the height lost per second.
    static let fallSpeed = 2.5

    private let source: SoundLevels
    private var version: Int
    private var target = LevelSmoother.silence
    private var values = LevelSmoother.silence
    private var heardAt = Date.distantPast
    private var updatedAt = Date.distantPast
    private var usualBass = 0.0

    init(source: SoundLevels = .shared) {
        self.source = source
        version = source.latest.version
    }

    /// Height of each band, 0...1.
    func levels(at date: Date) -> [Double] {
        advance(to: date)
        return values
    }

    /// 0...1. High when the bass is louder than usual, which is what a kick does.
    func kick(at date: Date) -> Double {
        advance(to: date)
        return min(max((bass - usualBass) * 2.5, 0), 1)
    }

    /// The 4 lowest bands, up to about 130 Hz.
    private var bass: Double { values.prefix(4).max() ?? 0 }

    private func advance(to date: Date) {
        let elapsed = min(max(date.timeIntervalSince(updatedAt), 0), 0.1)
        updatedAt = date
        let latest = source.latest
        if latest.version != version {
            version = latest.version
            heardAt = date
            target = Self.heights(of: latest.power)
        } else if date.timeIntervalSince(heardAt) > Self.timeout {
            target = Self.silence
        }
        for band in values.indices {
            values[band] = max(target[band], values[band] - elapsed * Self.fallSpeed)
        }
        usualBass += (bass - usualBass) * min(elapsed * 1.5, 1)
    }

    /// From -50 dB to -6 dB. High bands are always quieter in music: they are raised a little.
    static func heights(of power: SIMD16<Float>) -> [Double] {
        (0..<BandMeter.count).map { band in
            let level = 10 * log10(Double(max(power[band], 1e-10))) + Double(band)
            guard level.isFinite else { return 0 }
            return min(max((level + 50) / 44, 0), 1)
        }
    }
}
