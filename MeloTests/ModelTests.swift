import Foundation
import Testing
@testable import Melo

struct ModelTests {
    @Test func durationFormatting() {
 #expect(DurationFormatter.string(from: 0) == "0:00")
        #expect(DurationFormatter.string(from: 214) == "3:34")
        #expect(DurationFormatter.string(from: 3725) == "1:02:05")
 #expect(DurationFormatter.string(from: .nan) == "--:--")
    }

    @Test func repeatModeCycles() {
 #expect(RepeatMode.off.next == .all)
        #expect(RepeatMode.all.next == .one)
 #expect(RepeatMode.one.next == .off)
    }

    @Test func streamExpirationIsReadFromURL() throws {
 let url = try #require(URL(string: "https://example.googlevideo.com/videoplayback?expire=2000000000&itag=140"))
        let info = StreamInfo(trackID: "abc", url: url)
 #expect(info.expiresAt == Date(timeIntervalSince1970: 2_000_000_000))
        #expect(!info.isExpired(at: Date(timeIntervalSince1970: 1_999_000_000)))
 #expect(info.isExpired(at: Date(timeIntervalSince1970: 1_999_999_900))) // within the 5 min margin
    }

    @Test func streamWithoutExpireUsesDefaultLifetime() throws {
        let now = Date(timeIntervalSince1970: 1_000)
 let url = try #require(URL(string: "https://example.com/audio.m4a"))
 let info = StreamInfo(trackID: "abc", url: url, now: now)
        #expect(info.expiresAt == now.addingTimeInterval(StreamInfo.defaultLifetime))
    }

    @Test func searchItemIDsAreUniqueAcrossKinds() {
        let ids = PreviewData.searchResult.items.map(\.id)
 #expect(Set(ids).count == ids.count)
    }
}
