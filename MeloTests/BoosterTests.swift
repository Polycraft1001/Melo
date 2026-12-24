import AVFoundation
import Foundation
import Testing
@testable import Melo

struct BoosterTests {
    /// Highest level of a sine wave after the booster.
    private func peak(at frequency: Double, level: Double, booster: BoosterSetup) -> Double {
        let bus = EqualizerBus()
        var setup = EqualizerSetup()
        setup.booster = booster
        bus.send(setup)
        let processor = EqualizerProcessor(bus: bus)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44_100)!
        buffer.frameLength = 44_100
        let samples = buffer.floatChannelData![0]
        for index in 0..<44_100 { samples[index] = Float(level * sin(2 * .pi * frequency * Double(index) / 44_100)) }
        processor.prepare(format.streamDescription.pointee)
        processor.process(UnsafeMutableAudioBufferListPointer(buffer.mutableAudioBufferList), frames: 44_100)
        // The filter needs a moment to settle.
        let highest = (22_050..<44_100).map { abs(samples[$0]) }.max() ?? 0
        return Double(highest)
    }

    /// Change in dB of a quiet sine wave.
    private func gain(at frequency: Double, booster: BoosterSetup) -> Double {
        20 * log10(peak(at: frequency, level: 0.1, booster: booster) / 0.1)
    }

    @Test func powerRaisesQuietSounds() {
        let change = gain(at: 1_000, booster: BoosterSetup(isEnabled: true, power: 1, kick: 0))
        #expect(abs(change - BoosterSetup.maxPowerGain) < 0.3)
    }

    @Test func kickRaisesOnlyTheBass() {
        let booster = BoosterSetup(isEnabled: true, power: 0, kick: 1)
        #expect(gain(at: 45, booster: booster) > 5)
        #expect(abs(gain(at: 3_000, booster: booster)) < 0.3)
    }

    @Test func loudSoundsStayUnderTheMaximum() {
        let booster = BoosterSetup(isEnabled: true, power: 1, kick: 1)
        #expect(peak(at: 50, level: 1, booster: booster) < 1)
        #expect(peak(at: 1_000, level: 1, booster: booster) < 1)
    }

    @Test func nothingChangesWhenDisabled() {
        let result = peak(at: 50, level: 0.5, booster: BoosterSetup(isEnabled: false, power: 1, kick: 1))
        #expect(abs(result - 0.5) < 0.001)
    }

    @Test func settingsOfTheOldVersionAreKept() throws {
        let old = Data(#"{"isEnabled":true,"gains":[7,4,0,0,0]}"#.utf8)
        let setup = try JSONDecoder().decode(EqualizerSetup.self, from: old)
        #expect(setup.isEnabled)
        #expect(setup.gains == EqualizerPreset.bass.gains)
        #expect(setup.booster == BoosterSetup())
        let copy = try JSONDecoder().decode(EqualizerSetup.self, from: JSONEncoder().encode(setup))
        #expect(copy == setup)
    }
}

struct EffectAudioTests {
    private let base = URL(string: "https://a.googlevideo.com/hls/index.m3u8")!

    @Test func readsTheSegments() throws {
        let text = "#EXTM3U\n#EXT-X-VERSION:3\n#EXTINF:5.0,\nhttps://b.googlevideo.com/0/seg.ts\n#EXTINF:4.2,\n1/seg.ts\n#EXT-X-ENDLIST\n"
        let urls = try EffectAudio.segments(in: text, baseURL: base)
        #expect(urls.map(\.absoluteString) == ["https://b.googlevideo.com/0/seg.ts", "https://a.googlevideo.com/hls/1/seg.ts"])
    }

    @Test(arguments: [
        "#EXTM3U\n#EXTINF:5,\na.ts\n",
        "#EXTM3U\n#EXT-X-KEY:METHOD=AES-128,URI=\"k\"\n#EXTINF:5,\na.ts\n#EXT-X-ENDLIST",
        "#EXTM3U\n#EXT-X-MAP:URI=\"i.mp4\"\n#EXTINF:5,\na.m4s\n#EXT-X-ENDLIST",
        "#EXTM3U\n#EXTINF:9000,\na.ts\n#EXT-X-ENDLIST",
        "<html>",
    ])
    func refusesOtherPlaylists(text: String) {
        #expect(throws: EffectAudio.Failure.unsupportedPlaylist) { try EffectAudio.segments(in: text, baseURL: base) }
    }

    @Test func removesTheID3Tags() throws {
        let frame = Data([0xFF, 0xF1, 0x50, 0x80, 0x01, 0x00, 0xFC, 0x21])
        // Size written with 7 bits per byte: 0x01 0x02 = 130.
        let tag = Data([0x49, 0x44, 0x33, 4, 0, 0, 0, 0, 1, 2]) + Data(repeating: 0, count: 130)
        let cleaned = try EffectAudio.adtsFrames(in: tag + tag + frame)
        let untouched = try EffectAudio.adtsFrames(in: frame)
        #expect(cleaned == frame)
        #expect(untouched == frame)
        #expect(throws: EffectAudio.Failure.unsupportedSegment) { try EffectAudio.adtsFrames(in: tag) }
        #expect(throws: EffectAudio.Failure.unsupportedSegment) {
            try EffectAudio.adtsFrames(in: Data(repeating: 0x47, count: 188))
        }
    }

    @Test func recognisesHLS() {
        #expect(EffectAudio.isHLS(StreamInfo(trackID: "a", url: base)))
        #expect(EffectAudio.isHLS(StreamInfo(trackID: "a", url: URL(filePath: "/tmp/a.movpkg"))))
        #expect(!EffectAudio.isHLS(StreamInfo(trackID: "a", url: URL(filePath: "/tmp/a.aac"))))
    }

    /// Real track, opt-in like the other network tests.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MELO_LIVE_TESTS"] == "1"), .timeLimit(.minutes(1)))
    func realStreamBecomesAPlayableFile() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let stream = try await InnerTubeStreamResolver().resolve(trackID: "FGBhQbmPwH8")
        let result = try await EffectAudio(folder: folder).file(for: stream)
        let file = try #require(result)
        let asset = AVURLAsset(url: file.url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        let duration = try await asset.load(.duration).seconds
        #expect(tracks.count == 1)
        #expect(duration > 60)
    }
}
