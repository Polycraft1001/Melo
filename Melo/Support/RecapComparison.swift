import Foundation

extension ListeningRecap.Period {
    /// Period of the same length just before this one. Nil for "all".
    /// The current year is compared with the same dates of the previous year.
    func previousRange(now: Date, calendar: Calendar = .current) -> Range<Date>? {
        guard let start = start(now: now, calendar: calendar) else { return nil }
        let previous: (start: Date?, end: Date?)
        switch self {
        case .week: previous = (calendar.date(byAdding: .day, value: -7, to: start), start)
        case .month: previous = (calendar.date(byAdding: .day, value: -30, to: start), start)
        case .year: previous = (calendar.date(byAdding: .year, value: -1, to: start),
                                calendar.date(byAdding: .year, value: -1, to: now))
        case .all: return nil
        }
        guard let from = previous.start, let to = previous.end, from < to else { return nil }
        return from..<to
    }
}

/// Change of the main figures from one period to the next, in percent.
struct RecapComparison: Equatable, Sendable {
    var plays: Int
    /// Nil when no duration was known in the previous period.
    var listeningTime: Int?

    /// Nil when there is nothing to compare with.
    init?(current: ListeningRecap, previous: ListeningRecap) {
        guard let plays = Self.change(from: Double(previous.playCount), to: Double(current.playCount)) else { return nil }
        self.plays = plays
        listeningTime = Self.change(from: previous.listeningTime, to: current.listeningTime)
    }

    static func change(from old: Double, to new: Double) -> Int? {
        guard old > 0 else { return nil }
        return Int(((new - old) / old * 100).rounded())
    }

    static func text(_ change: Int) -> String {
        change > 0 ? "+\(change) %" : "\(change) %"
    }
}
