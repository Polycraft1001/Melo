import Foundation
import Testing
@testable import Melo

/// Deterministic generator so shuffle tests are reproducible.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
 return z ^ (z >> 31)
    }
}

struct PlaybackQueueTests {
    private let tracks = (1...6).map {
        Track(id: "t\($0)", title: "Titre \($0)", artistName: "Artiste")
    }

    private func ids(_ items: [QueueItem]) -> [String] { items.map(\.track.id) }

    @Test func replaceStartsAtRequestedIndex() {
 var queue = PlaybackQueue()
        queue.replace(with: tracks, startAt: 2)
        #expect(queue.current?.id == "t3")
 #expect(ids(queue.upcoming) == ["t4", "t5", "t6"])
    }

    @Test func emptyReplaceHasNoCurrent() {
 var queue = PlaybackQueue()
        queue.replace(with: [], startAt: 0)
        #expect(queue.current == nil)
        #expect(queue.advance(automatic: false) == nil)
    }

    @Test func advanceStopsAtEndWhenRepeatOff() {
 var queue = PlaybackQueue()
        queue.replace(with: tracks, startAt: 5)
        #expect(!queue.hasNext)
 #expect(queue.advance(automatic: true) == nil)
 #expect(queue.current?.id == "t6")
    }

    @Test func repeatAllWrapsAround() {
        var queue = PlaybackQueue()
 queue.replace(with: tracks, startAt: 5)
 queue.repeatMode = .all
        #expect(queue.advance(automatic: true)?.id == "t1")
    }

    @Test func repeatOneOnlyAppliesToAutomaticAdvance() {
        var queue = PlaybackQueue()
        queue.replace(with: tracks, startAt: 0)
        queue.repeatMode = .one
        #expect(queue.nextTrack?.id == "t1")
        #expect(queue.advance(automatic: true)?.id == "t1")
        #expect(queue.advance(automatic: false)?.id == "t2")
    }

    @Test func goBackStaysAtStartOrWrapsWithRepeat() {
        var queue = PlaybackQueue()
 queue.replace(with: tracks, startAt: 0)
 #expect(queue.goBack()?.id == "t1")
        queue.repeatMode = .all
        #expect(queue.goBack()?.id == "t6")
        #expect(queue.goBack()?.id == "t5")
    }

    @Test func playNextInsertsRightAfterCurrent() {
        var queue = PlaybackQueue()
 queue.replace(with: tracks, startAt: 1)
 queue.playNext([Track(id: "x", title: "X", artistName: "A")])
 #expect(ids(queue.upcoming).prefix(2) == ["x", "t3"])
    }

    @Test func appendToEmptyQueueSetsCurrent() {
 var queue = PlaybackQueue()
        queue.append(Array(tracks.prefix(2)))
 #expect(queue.current?.id == "t1")
        queue.append([tracks[5]])
        #expect(ids(queue.upcoming) == ["t2", "t6"])
    }

    @Test func duplicateTracksGetDistinctQueueIDs() {
 var queue = PlaybackQueue()
        queue.replace(with: [tracks[0], tracks[0]], startAt: 0)
        #expect(Set(queue.items.map(\.id)).count == 2)
    }

    @Test func shuffleKeepsCurrentFirstAndAllItems() {
 var queue = PlaybackQueue()
        var generator = SeededGenerator(seed: 42)
        queue.replace(with: tracks, startAt: 3)
        queue.setShuffled(true, using: &generator)
 #expect(queue.isShuffled)
 #expect(queue.currentIndex == 0)
 #expect(queue.current?.id == "t4")
        #expect(Set(ids(queue.items)) == Set(tracks.map(\.id)))
    }

    @Test func unshuffleRestoresOrderAndKeepsCurrent() {
        var queue = PlaybackQueue()
 var generator = SeededGenerator(seed: 7)
 queue.replace(with: tracks, startAt: 0)
 queue.setShuffled(true, using: &generator)
        queue.advance(automatic: false)
        let playing = queue.current?.id
        queue.setShuffled(false)
 #expect(ids(queue.items) == tracks.map(\.id))
 #expect(queue.current?.id == playing)
    }

    @Test func playNextWhileShuffledSurvivesUnshuffle() {
        var queue = PlaybackQueue()
        var generator = SeededGenerator(seed: 1)
 queue.replace(with: tracks, startAt: 2)
 queue.setShuffled(true, using: &generator)
        queue.playNext([Track(id: "x", title: "X", artistName: "A")])
        #expect(queue.upcoming.first?.track.id == "x")
        queue.setShuffled(false)
        #expect(ids(queue.items) == ["t1", "t2", "t3", "x", "t4", "t5", "t6"])
    }

    @Test func removeNeverRemovesCurrent() {
        var queue = PlaybackQueue()
 queue.replace(with: tracks, startAt: 1)
 let all = Set(queue.items.map(\.id))
        queue.remove(all)
        #expect(ids(queue.items) == ["t2"])
        #expect(queue.current?.id == "t2")
    }

    @Test func moveUpcomingReordersOnlyUpcoming() {
        var queue = PlaybackQueue()
 queue.replace(with: tracks, startAt: 1)
 // upcoming = t3 t4 t5 t6 → move t6 to the top
 queue.moveUpcoming(fromOffsets: [3], toOffset: 0)
        #expect(ids(queue.items) == ["t1", "t2", "t6", "t3", "t4", "t5"])
 #expect(queue.current?.id == "t2")
    }

    @Test func clearKeepsRepeatMode() {
        var queue = PlaybackQueue()
 queue.replace(with: tracks, startAt: 0)
 queue.repeatMode = .all
        queue.clear()
 #expect(queue.isEmpty)
        #expect(queue.repeatMode == .all)
    }

    @Test(arguments: [
        (IndexSet([0]), 3, [1, 2, 0, 3]),
        (IndexSet([3]), 0, [3, 0, 1, 2]),
        (IndexSet([0, 2]), 4, [1, 3, 0, 2]),
    ])
    func arrayMoveMatchesSwiftUISemantics(source: IndexSet, destination: Int, expected: [Int]) {
        var values = [0, 1, 2, 3]
        values.moveElements(fromOffsets: source, toOffset: destination)
        #expect(values == expected)
    }
}
