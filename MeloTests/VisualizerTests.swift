import AVFoundation
import SwiftUI
import Testing
@testable import Melo

struct VisualizerTests {
    /// Power of each band after a quarter of a second of a sine wave.
    private func measure(_ frequency: Double, setup: EqualizerSetup) -> (power: SIMD16<Float>, version: Int) {
        let bus = EqualizerBus()
        bus.send(setup)
        let levels = SoundLevels()
        let processor = EqualizerProcessor(bus: bus, levels: levels)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 11_025)!
        buffer.frameLength = 11_025
        for channel in 0..<2 {
            let samples = buffer.floatChannelData![channel]
            for index in 0..<11_025 { samples[index] = Float(0.5 * sin(2 * .pi * frequency * Double(index) / 44_100)) }
        }
        processor.prepare(format.streamDescription.pointee)
        processor.process(UnsafeMutableAudioBufferListPointer(buffer.mutableAudioBufferList), frames: 11_025)
        return levels.latest
    }

    @Test(arguments: [1, 8, 13])
    func eachBandHearsItsFrequency(band: Int) {
        var setup = EqualizerSetup()
        setup.showsVisualizer = true
        let power = measure(BandMeter.frequency(of: band), setup: setup).power
        let loudest = (0..<BandMeter.count).max { power[$0] < power[$1] }
        #expect(loudest == band)
    }

    @Test func nothingIsMeasuredWhenHidden() {
        #expect(measure(100, setup: EqualizerSetup()).version == 0)
    }

    @Test func levelsRiseThenFall() {
        let source = SoundLevels()
        let smoother = LevelSmoother(source: source)
        let start = Date(timeIntervalSince1970: 1_000)
        #expect(smoother.levels(at: start) == LevelSmoother.silence)
        source.publish(SIMD16<Float>(repeating: 0.25))
        let high = smoother.levels(at: start.addingTimeInterval(0.03))[0]
        #expect(high > 0.9)
        // No new measure: back to silence.
        var last = high
        for step in 1...40 { last = smoother.levels(at: start.addingTimeInterval(0.03 + Double(step) * 0.05))[0] }
        #expect(last == 0)
    }

    @Test func aKickIsLouderThanUsual() {
        let source = SoundLevels()
        let smoother = LevelSmoother(source: source)
        let start = Date(timeIntervalSince1970: 1_000)
        #expect(smoother.kick(at: start) == 0)
        source.publish(SIMD16<Float>(repeating: 0.25))
        #expect(smoother.kick(at: start.addingTimeInterval(0.03)) > 0.5)
    }

    @Test func visualizerNeedsTheTapButKeepsTheSound() throws {
        var setup = EqualizerSetup()
        setup.showsVisualizer = true
        #expect(setup.hasEffect && !setup.changesSound)
        let old = Data(#"{"isEnabled":false,"gains":[0,0,0,0,0]}"#.utf8)
        #expect(try JSONDecoder().decode(EqualizerSetup.self, from: old).showsVisualizer == false)
    }

    @Test func boosterButtonAlwaysDoesSomething() {
        var booster = BoosterSetup(isEnabled: false, power: 0, kick: 0)
        booster.toggle()
        #expect(booster.isActive)
        booster.power = 0.8
        booster.toggle()
        #expect(!booster.isActive && booster.power == 0.8)
    }

    @MainActor
    @Test func everyStyleIsDrawn() {
        let levels = (0..<BandMeter.count).map { Double($0) / Double(BandMeter.count - 1) }
        for kind in ThemeScrubberKind.allCases {
            let view = Canvas { context, size in
                VisualizerArt.draw(kind, levels: levels, in: context, size: size, second: .pink)
            }
            .frame(width: 300, height: 40)
            #expect(ImageRenderer(content: view).uiImage != nil)
        }
        let live = KickPulse(isRunning: true) { SoundVisualizer(isPlaying: true).frame(width: 300, height: 40) }
        #expect(ImageRenderer(content: live).uiImage != nil)
    }
}
