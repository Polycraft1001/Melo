import Foundation

/// Listening recap computed from the history (no network, no extra storage).
struct ListeningRecap: Equatable, Sendable {
    enum Period: String, CaseIterable, Identifiable, Sendable {
 case week, month, year, all
 var id: Self { self }
        var label: String {
     switch self {
     case .week: String(localized: "7 jours")
     case .month: String(localized: "30 jours")
     case .year: String(localized: "Cette année")
     case .all: String(localized: "Tout")
     }
        }

 func start(now: Date, calendar: Calendar = .current) -> Date? {
     switch self {
     case .week: calendar.date(byAdding: .day, value: -7, to: now)
     case .month: calendar.date(byAdding: .day, value: -30, to: now)
     case .year: calendar.dateInterval(of: .year, for: now)?.start
     case .all: nil
     }
 }
    }

    struct Play: Equatable, Sendable {
        var track: Track
 var playedAt: Date
    }

    struct Ranked<Item: Equatable & Sendable>: Equatable, Sendable {
 var item: Item
 var count: Int
    }

    var playCount: Int
    /// Sum of the known track durations (an estimate: a play may have been skipped early).
    var listeningTime: TimeInterval
    var distinctTracks: Int
    var distinctArtists: Int
    var topTracks: [Ranked<Track>]
    var topArtists: [Ranked<String>]
    /// Plays per hour of the day (0–23).
    var hours: [Int]
    var busiestHour: Int?
    /// Longest run of consecutive days with at least one play.
    var longestStreak: Int

    static func make(_ plays: [Play], period: Period, now: Date = .now, calendar: Calendar = .current, limit: Int = 5) -> ListeningRecap {
        let start = period.start(now: now, calendar: calendar)
        let plays = plays.filter { start == nil || $0.playedAt >= start! }

        func ranked<Key: Hashable>(_ key: (Play) -> Key) -> [(Key, Int, Date)] {
     var counts: [Key: (Int, Date)] = [:]
     for play in plays {
  let k = key(play)
  let previous = counts[k] ?? (0, .distantPast)
  counts[k] = (previous.0 + 1, max(previous.1, play.playedAt))
     }
     // Ties: most recently played first, so the order is stable and meaningful.
     return counts.map { ($0.key, $0.value.0, $0.value.1) }
  .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.2 > $1.2 }
 }

 let trackRanking = ranked { $0.track.id }
 let latestTrack = Dictionary(plays.map { ($0.track.id, $0.track) }, uniquingKeysWith: { first, _ in first })
 let artistRanking = ranked { HomeViewModel.mainArtist($0.track.artistName) }.filter { !$0.0.isEmpty }

 var hours = Array(repeating: 0, count: 24)
 for play in plays { hours[calendar.component(.hour, from: play.playedAt)] += 1 }
        let busiest = hours.max().flatMap { $0 > 0 ? hours.firstIndex(of: $0) : nil }

 return ListeningRecap(
     playCount: plays.count,
     listeningTime: plays.compactMap(\.track.duration).reduce(0, +),
     distinctTracks: trackRanking.count,
     distinctArtists: artistRanking.count,
     topTracks: trackRanking.prefix(limit).compactMap { id, count, _ in latestTrack[id].map { Ranked(item: $0, count: count) } },
     topArtists: artistRanking.prefix(limit).map { Ranked(item: $0.0, count: $0.1) },
     hours: hours,
     busiestHour: busiest,
     longestStreak: streak(plays.map(\.playedAt), calendar: calendar))
    }

    static func streak(_ dates: [Date], calendar: Calendar) -> Int {
 let days = Set(dates.map { calendar.startOfDay(for: $0) }).sorted()
 var best = 0, current = 0
 var previous: Date?
 for day in days {
     if let previous, calendar.date(byAdding: .day, value: 1, to: previous) == day { current += 1 } else { current = 1 }
     best = max(best, current)
     previous = day
 }
        return best
    }
}
