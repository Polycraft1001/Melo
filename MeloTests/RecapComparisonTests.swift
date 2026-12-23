import Foundation
import Testing
@testable import Melo

struct RecapComparisonTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }

    private func recap(plays: Int, duration: TimeInterval? = 200) -> ListeningRecap {
        let track = Track(id: "a", title: "A", artistName: "B", duration: duration)
        return ListeningRecap.make((0..<plays).map { .init(track: track, playedAt: Date(timeIntervalSince1970: Double($0))) },
                                   period: .all)
    }

    @Test func previousWeekEndsWhereThisOneStarts() throws {
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 12)))
        let range = try #require(ListeningRecap.Period.week.previousRange(now: now, calendar: calendar))
        #expect(range.upperBound == ListeningRecap.Period.week.start(now: now, calendar: calendar))
        #expect(range.lowerBound == calendar.date(byAdding: .day, value: -14, to: now))
        #expect(ListeningRecap.Period.all.previousRange(now: now, calendar: calendar) == nil)
    }

    @Test func changesAreInPercent() {
        #expect(RecapComparison(current: recap(plays: 3), previous: recap(plays: 2))?.plays == 50)
        #expect(RecapComparison(current: recap(plays: 1), previous: recap(plays: 2))?.listeningTime == -50)
        #expect(RecapComparison(current: recap(plays: 1), previous: recap(plays: 0)) == nil)
        #expect(RecapComparison(current: recap(plays: 1), previous: recap(plays: 1, duration: nil))?.listeningTime == nil)
        #expect(RecapComparison.text(50) == "+50 %")
    }
}
