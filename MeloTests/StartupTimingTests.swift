import Foundation
import Testing
import YouTubeKit
@testable import Melo

/// Measures how long a track takes to become playable. Opt-in like the other live tests.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["MELO_LIVE_TESTS"] == "1"))
struct StartupTimingTests {
    @Test(.timeLimit(.minutes(1)))
    func resolutionTiming() async throws {
 let clock = ContinuousClock()
 let resolver = StreamResolver()

 let warmStart = clock.now
 await resolver.warmUp()
 let warmTime = clock.now - warmStart

 var lines = ["warm-up: \(warmTime)"]
 for id in ["FGBhQbmPwH8", "khnokW3Mw24"] {
     let start = clock.now
     let info = try await resolver.resolve(trackID: id)
     let resolveTime = clock.now - start

     var request = URLRequest(url: info.url)
     request.setValue("bytes=0-1023", forHTTPHeaderField: "Range")
     let (_, response) = try await URLSession.shared.data(for: request)
     let status = (response as? HTTPURLResponse)?.statusCode ?? -1
     lines.append("\(id): resolve \(resolveTime), immediate HTTP \(status)")
     #expect(status == 200 || status == 206, "URL must be usable without waiting")
 }
 print("[TIMING] " + lines.joined(separator: " | "))
    }
}
