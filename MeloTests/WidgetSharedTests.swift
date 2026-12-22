import Foundation
import Testing
@testable import Melo

@Suite struct WidgetSharedTests {
    private func recent(_ id: String) -> WidgetRecent { WidgetRecent(id: id, title: id, artist: "A") }

    @Test func recentsStayUniqueOrderedAndLimited() {
        var list: [WidgetRecent] = []
        for index in 0..<10 { list = WidgetRecent.adding(recent("\(index)"), to: list) }
        #expect(list.map(\.id) == ["9", "8", "7", "6", "5", "4"])
 #expect(WidgetRecent.adding(recent("7"), to: list).map(\.id) == ["7", "9", "8", "6", "5", "4"])
    }

    @Test func widgetReloadsOnlyOnVisibleChange() {
 let start = Date(timeIntervalSince1970: 1_000)
 let base = WidgetTrack(id: "a", title: "A", artist: "B", isPlaying: true, updatedAt: start,
          startedAt: start, elapsed: 0, duration: 200)
        var later = base
 later.elapsed = 60
 #expect(LiveActivityController.isVisibleChange(from: nil, to: base))
        #expect(!LiveActivityController.isVisibleChange(from: base, to: later))
        var seeked = base
        seeked.startedAt = start.addingTimeInterval(-30)
 #expect(LiveActivityController.isVisibleChange(from: base, to: seeked))
        var paused = base
        paused.isPlaying = false
        #expect(LiveActivityController.isVisibleChange(from: base, to: paused))
    }

    /// Data written by the previous version has no progress fields.
    @Test func oldWidgetTrackStillDecodes() throws {
        let json = #"{"id":"a","title":"A","artist":"B","isPlaying":false,"updatedAt":0}"#
        let track = try JSONDecoder().decode(WidgetTrack.self, from: Data(json.utf8))
 #expect(track.id == "a")
 #expect(track.duration == nil)
    }
}
