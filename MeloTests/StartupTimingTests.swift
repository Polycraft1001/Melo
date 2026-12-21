import AVFoundation
import Foundation
import Testing
import YouTubeKit
@testable import Melo

/// Measures how long a track takes to become playable. Opt-in like the other live tests.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["MELO_LIVE_TESTS"] == "1"), .serialized)
struct StartupTimingTests {
    static let ids = ["FGBhQbmPwH8", "khnokW3Mw24"]

    /// Fast path: InnerTube VISIONOS → audio-only HLS playlist.
    @Test(.timeLimit(.minutes(1)))
    func fastResolutionTiming() async throws {
        let clock = ContinuousClock()
        let resolver = InnerTubeStreamResolver()
        var lines: [String] = []
        for id in Self.ids {
     let start = clock.now
     let info = try await resolver.resolve(trackID: id)
     let resolveTime = clock.now - start
     let (data, response) = try await URLSession.shared.data(from: info.url)
     let status = (response as? HTTPURLResponse)?.statusCode ?? -1
     let playlist = String(decoding: data, as: UTF8.self)
     let segments = playlist.components(separatedBy: "#EXTINF").count - 1
     lines.append("\(id): resolve \(resolveTime), playlist HTTP \(status), \(segments) segments")
     #expect(status == 200)
     #expect(segments > 10)
     #expect(resolveTime < .seconds(3), "the fast path must stay fast")
 }
        print("[TIMING fast] " + lines.joined(separator: " | "))
    }

    /// Time from "play" to audible progress with AVPlayer, then a seek to the middle.
    @MainActor @Test(.timeLimit(.minutes(1)))
    func avPlayerStartAndSeek() async throws {
        let clock = ContinuousClock()
 let start = clock.now
        let info = try await InnerTubeStreamResolver().resolve(trackID: Self.ids[0])
        let item = AVPlayerItem(asset: AVURLAsset(url: info.url))
        let player = AVPlayer(playerItem: item)
        player.automaticallyWaitsToMinimizeStalling = false
 player.play()

        while player.currentTime().seconds < 0.2 {
     #expect(item.status != .failed, "\(String(describing: item.error))")
     if item.status == .readyToPlay, player.rate == 0 { player.play() }
     try await Task.sleep(for: .milliseconds(50))
     if clock.now - start > .seconds(20) { Issue.record("no playback after 20 s"); return }
        }
 let startTime = clock.now - start

        let seekStart = clock.now
        let tolerance = CMTime(seconds: 0.5, preferredTimescale: 600)
        await player.seek(to: CMTime(seconds: 120, preferredTimescale: 600),
     toleranceBefore: tolerance, toleranceAfter: tolerance)
               while player.currentTime().seconds < 120.2 {
     if player.rate == 0 { player.play() }
     try await Task.sleep(for: .milliseconds(50))
     if clock.now - seekStart > .seconds(15) { Issue.record("seek did not resume (t=\(player.currentTime().seconds), rate \(player.rate), \(String(describing: item.errorLog()?.events.last?.errorComment)))"); return }
 }
        let seekTime = clock.now - seekStart
        player.pause()
        print("[TIMING player] play → audio: \(startTime) | seek 120 s → audio: \(seekTime)")
        #expect(startTime < .seconds(5))
    }

    /// Slow fallback, kept to compare: YouTubeKit local extraction.
    @Test(.timeLimit(.minutes(1)))
    func youTubeKitResolutionTiming() async throws {
 let clock = ContinuousClock()
        let start = clock.now
 _ = try await StreamResolver().resolve(trackID: Self.ids[0])
 print("[TIMING YouTubeKit] \(Self.ids[0]): \(clock.now - start)")
    }
}
