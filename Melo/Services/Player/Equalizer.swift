import AVFoundation
import MediaToolbox
import Observation
import os

/// Gains in dB of the 5 bands.
struct EqualizerSetup: Codable, Equatable, Sendable {
    static let frequencies: [Double] = [60, 230, 910, 3_600, 14_000]
    static let gainRange: ClosedRange<Double> = -12...12

    var isEnabled = false
    var gains = [Double](repeating: 0, count: EqualizerSetup.frequencies.count)

    var isActive: Bool { isEnabled && gains.contains { $0 != 0 } }

    /// Whatever was saved: right number of bands, in the range.
    func sanitized() -> EqualizerSetup {
        var copy = self
        copy.gains = Self.frequencies.indices.map { index in
            guard gains.indices.contains(index), gains[index].isFinite else { return 0 }
            return min(max(gains[index], Self.gainRange.lowerBound), Self.gainRange.upperBound)
        }
        return copy
    }
}

enum EqualizerPreset: String, CaseIterable, Identifiable {
    case flat, bass, voice, treble, party

    var id: String { rawValue }

    var title: String {
        switch self {
        case .flat: L("Neutre")
        case .bass: L("Basses")
        case .voice: L("Voix")
        case .treble: L("Aigus")
        case .party: L("Fête")
        }
    }

    var gains: [Double] {
        switch self {
        case .flat: [0, 0, 0, 0, 0]
        case .bass: [7, 4, 0, 0, 0]
        case .voice: [-3, 0, 4, 3, -1]
        case .treble: [0, 0, 0, 3, 6]
        case .party: [6, 2, -1, 2, 5]
        }
    }
}

/// Values read by the audio thread, written by the settings.
final class EqualizerBus: Sendable {
    static let shared = EqualizerBus()
    private let state = OSAllocatedUnfairLock(initialState: (setup: EqualizerSetup(), version: 0))

    func send(_ setup: EqualizerSetup) {
        state.withLock { $0 = (setup, $0.version + 1) }
    }

    /// `nil` when nothing changed since `version`, or when the settings are being written:
    /// the audio thread must never wait.
    func change(since version: Int) -> (setup: EqualizerSetup, version: Int)? {
        let latest = state.withLockIfAvailable { $0.version == version ? nil : $0 }
        return latest ?? nil
    }
}

@MainActor
@Observable
final class EqualizerSettings {
    static let shared = EqualizerSettings()

    var setup: EqualizerSetup {
        didSet {
            defaults.set(try? JSONEncoder().encode(setup), forKey: Self.key)
            bus.send(setup)
        }
    }

    var preset: EqualizerPreset? { EqualizerPreset.allCases.first { $0.gains == setup.gains } }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let bus: EqualizerBus
    private static let key = "playback.equalizer"

    init(defaults: UserDefaults = .standard, bus: EqualizerBus = .shared) {
        self.defaults = defaults
        self.bus = bus
        let saved = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(EqualizerSetup.self, from: $0) }
        let initial = (saved ?? EqualizerSetup()).sanitized()
        setup = initial
        bus.send(initial)
    }
}

/// Peaking filter ("Audio EQ Cookbook", Robert Bristow-Johnson).
struct PeakingFilter: Sendable {
    private var b0: Float = 1, b1: Float = 0, b2: Float = 0, a1: Float = 0, a2: Float = 0
    private var z1: Float = 0, z2: Float = 0

    /// Changes the curve and keeps the state, to avoid a click.
    mutating func tune(frequency: Double, gain: Double, sampleRate: Double) {
        let amplitude = pow(10, gain / 40)
        let omega = 2 * Double.pi * min(frequency, sampleRate * 0.45) / sampleRate
        let alpha = sin(omega) / 2
        let scale = 1 + alpha / amplitude
        b0 = Float((1 + alpha * amplitude) / scale)
        b1 = Float(-2 * cos(omega) / scale)
        b2 = Float((1 - alpha * amplitude) / scale)
        a1 = b1
        a2 = Float((1 - alpha / amplitude) / scale)
    }

    mutating func process(_ input: Float) -> Float {
        let output = b0 * input + z1
        z1 = b1 * input - a1 * output + z2
        z2 = b2 * input - a2 * output
        return output
    }
}

/// Filters of one playing file. After `init`, only the audio thread uses it.
final class EqualizerProcessor: @unchecked Sendable {
    private let bus: EqualizerBus
    private var version = -1
    private var setup = EqualizerSetup()
    private var filters: [[PeakingFilter]] = []
    private var preamp: Float = 1
    private var sampleRate = 44_100.0
    private var isSupported = false
    private var isInterleaved = false

    init(bus: EqualizerBus = .shared) { self.bus = bus }

    func prepare(_ format: AudioStreamBasicDescription) {
        sampleRate = format.mSampleRate
        isInterleaved = format.mFormatFlags & kAudioFormatFlagIsNonInterleaved == 0
        isSupported = format.mFormatID == kAudioFormatLinearPCM && format.mBitsPerChannel == 32
            && format.mFormatFlags & kAudioFormatFlagIsFloat != 0 && sampleRate > 0
        let bands = [PeakingFilter](repeating: PeakingFilter(), count: EqualizerSetup.frequencies.count)
        filters = Array(repeating: bands, count: max(Int(format.mChannelsPerFrame), 1))
        tune()
    }

    func process(_ buffers: UnsafeMutableAudioBufferListPointer, frames: Int) {
        guard isSupported else { return }
        if let change = bus.change(since: version) {
            (setup, version) = change
            tune()
        }
        guard setup.isActive else { return }
        if isInterleaved {
            guard let buffer = buffers.first, let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { return }
            let channels = Int(buffer.mNumberChannels)
            for channel in 0..<min(channels, filters.count) {
                run(data + channel, stride: channels, frames: frames, channel: channel)
            }
        } else {
            for (channel, buffer) in buffers.enumerated() where channel < filters.count {
                guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                run(data, stride: 1, frames: frames, channel: channel)
            }
        }
    }

    private func run(_ samples: UnsafeMutablePointer<Float>, stride: Int, frames: Int, channel: Int) {
        for frame in 0..<frames {
            var value = samples[frame * stride] * preamp
            for band in EqualizerSetup.frequencies.indices { value = filters[channel][band].process(value) }
            samples[frame * stride] = value
        }
    }

    private func tune() {
        // Lowered by the largest boost, so that loud passages do not saturate.
        preamp = Float(pow(10, -max(setup.gains.max() ?? 0, 0) / 20))
        for channel in filters.indices {
            for (band, frequency) in EqualizerSetup.frequencies.enumerated() {
                filters[channel][band].tune(frequency: frequency, gain: setup.gains[band], sampleRate: sampleRate)
            }
        }
    }
}

/// Connects the filters to AVPlayer. Only for plain files: iOS never calls an audio tap for HLS.
enum Equalizer {
    @MainActor
    static func audioMix(for asset: AVURLAsset) async -> AVAudioMix? {
        _ = EqualizerSettings.shared // reads the saved values the first time
        guard let track = try? await asset.loadTracks(withMediaType: .audio).first, let tap = makeTap() else { return nil }
        let parameters = AVMutableAudioMixInputParameters(track: track)
        parameters.audioTapProcessor = tap
        let mix = AVMutableAudioMix()
        mix.inputParameters = [parameters]
        return mix
    }

    /// The callbacks run on the audio thread: nothing here may belong to the main actor.
    nonisolated static func makeTap() -> MTAudioProcessingTap? {
        let processor = Unmanaged.passRetained(EqualizerProcessor())
        var callbacks = MTAudioProcessingTapCallbacks(
            version: kMTAudioProcessingTapCallbacksVersion_0,
            clientInfo: processor.toOpaque(),
            init: { _, clientInfo, storage in storage.pointee = clientInfo },
            finalize: { tap in
                Unmanaged<EqualizerProcessor>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).release()
            },
            prepare: { tap, _, format in
                Unmanaged<EqualizerProcessor>.fromOpaque(MTAudioProcessingTapGetStorage(tap))
                    .takeUnretainedValue().prepare(format.pointee)
            },
            unprepare: nil,
            process: { tap, frames, _, buffers, framesOut, flagsOut in
                guard MTAudioProcessingTapGetSourceAudio(tap, frames, buffers, flagsOut, nil, framesOut) == noErr else { return }
                Unmanaged<EqualizerProcessor>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).takeUnretainedValue()
                    .process(UnsafeMutableAudioBufferListPointer(buffers), frames: Int(framesOut.pointee))
            })
        let created = output {
            MTAudioProcessingTapCreate(kCFAllocatorDefault, &callbacks, kMTAudioProcessingTapCreationFlag_PostEffects, $0)
        }
        guard let created else {
            processor.release()
            return nil
        }
        return retained(created)
    }

    // The type returned by MTAudioProcessingTapCreate depends on the version of the SDK.
    private static func output<Value>(_ body: (UnsafeMutablePointer<Value?>) -> OSStatus) -> Value? {
        var value: Value?
        return body(&value) == noErr ? value : nil
    }
    private static func retained(_ tap: Unmanaged<MTAudioProcessingTap>) -> MTAudioProcessingTap { tap.takeRetainedValue() }
    private static func retained(_ tap: MTAudioProcessingTap) -> MTAudioProcessingTap { tap }
}
