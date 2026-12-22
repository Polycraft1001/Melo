import Foundation
import Testing
@testable import Melo

struct SleepTimerTests {
    private let start = Date(timeIntervalSince1970: 1_000)

    @Test func minutesGiveADeadline() {
 let timer = SleepTimer(choice: .minutes(15), start: start)
        #expect(timer.deadline == start.addingTimeInterval(900))
 #expect(timer.remainingText(now: start.addingTimeInterval(60)) == "14:00 restantes")
 #expect(timer.remainingText(now: start.addingTimeInterval(2000)) == "0:00 restantes")
    }

    @Test func endOfTrackHasNoDeadline() {
        let timer = SleepTimer(choice: .endOfTrack, start: start)
        #expect(timer.deadline == nil)
        #expect(timer.remainingText(now: start) == "Fin du titre")
    }

    @Test func labels() {
 #expect(SleepTimer.Choice.minutes(30).label == "30 min")
        #expect(SleepTimer.Choice.minutes(60).label == "1 h")
        #expect(SleepTimer.Choice.presets.count == 6)
    }

    @MainActor @Test func serviceTimerCanBeCancelled() {
 let service = AppEnvironment.preview().player
 service.setSleepTimer(.minutes(5))
 #expect(service.sleepTimer?.choice == .minutes(5))
 service.setSleepTimer(nil)
 #expect(service.sleepTimer == nil)
    }
}
