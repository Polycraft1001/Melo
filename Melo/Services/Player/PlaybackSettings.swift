import Foundation
import Observation

/// Persisted playback preferences: volume normalisation, fades between tracks, speed and clips.
@MainActor
@Observable
final class PlaybackSettings {
    var normalizeVolume: Bool { didSet { defaults.set(normalizeVolume, forKey: Key.normalize) } }
    /// 0 = off. Fade-out at the end of a track and fade-in at the start of the next one.
    var fadeDuration: Double { didSet { defaults.set(fadeDuration, forKey: Key.fade) } }
    /// Plays the end of a track and the start of the next one together during the fade.
    var overlapsTracks: Bool { didSet { defaults.set(overlapsTracks, forKey: Key.overlap) } }
    /// Shows the YouTube clip instead of the cover in the full player.
    var showsVideoClips: Bool { didSet { defaults.set(showsVideoClips, forKey: Key.clips) } }
    /// 1 = normal speed. The pitch does not change.
    var speed: Double {
        didSet {
            defaults.set(speed, forKey: Key.speed)
            if speed != oldValue { onSpeedChange?() }
        }
    }

    static let fadeRange: ClosedRange<Double> = 0...12
    static let speedRange: ClosedRange<Double> = 0.5...2

    /// Installed by `PlayerService`.
    @ObservationIgnored var onSpeedChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults
    private enum Key {
        static let normalize = "playback.normalizeVolume"
        static let fade = "playback.fadeDuration"
        static let overlap = "playback.overlapsTracks"
        static let clips = "playback.showsVideoClips"
        static let speed = "playback.speed"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        normalizeVolume = defaults.object(forKey: Key.normalize) as? Bool ?? true
        fadeDuration = min(max(defaults.object(forKey: Key.fade) as? Double ?? 0, Self.fadeRange.lowerBound), Self.fadeRange.upperBound)
        overlapsTracks = defaults.bool(forKey: Key.overlap)
        showsVideoClips = defaults.bool(forKey: Key.clips)
        speed = min(max(defaults.object(forKey: Key.speed) as? Double ?? 1, Self.speedRange.lowerBound), Self.speedRange.upperBound)
    }

    // MARK: - Pure rules (unit-tested)

    /// Gain that brings a track to YouTube's target loudness. Only quiet-down is applied
    /// (AVPlayer volume cannot exceed 1), with a floor so a wrong value never mutes a track.
    nonisolated static func normalizationGain(loudnessDB: Double?) -> Float {
        guard let db = loudnessDB, db > 0 else { return 1 }
        return Float(max(pow(10, -db / 20), 0.25))
    }

    /// Fade factor at `time` in a track of `duration`: rises over the first `fade` seconds,
    /// falls over the last `fade` seconds, 1 in between. Short tracks use at most a third each side.
    nonisolated static func fadeFactor(time: Double, duration: Double?, fade: Double) -> Float {
        guard fade > 0 else { return 1 }
        let fade = duration.map { min(fade, $0 / 3) } ?? fade
        guard fade > 0 else { return 1 }
        var factor = min(1, max(0, time / fade))
        if let duration { factor = min(factor, max(0, (duration - time) / fade)) }
        return Float(factor)
    }

    /// True during the last `fade` seconds, when the next track may start over this one.
    /// Too close to the end, the normal change of track is cleaner.
    nonisolated static func isInOverlap(time: Double, duration: Double, fade: Double) -> Bool {
        let remaining = duration - time
        return fade > 0 && remaining > 0.5 && remaining <= min(fade, duration / 3)
    }
}
