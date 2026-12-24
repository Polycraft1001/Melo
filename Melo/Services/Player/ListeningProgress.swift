import Foundation

/// How long an item was really listened to, for scrobbling.
/// Rule of ListenBrainz and Last.fm: half of the track or 4 minutes, whichever comes first.
struct ListeningProgress: Equatable, Sendable {
    var itemID: UUID?
    private(set) var seconds: TimeInterval = 0
    private var startedAt: Date?
    private var lastPosition: TimeInterval?
    private var isComplete = false

    /// Larger steps between two updates come from a seek.
    private static let largestStep: TimeInterval = 2.5
    static let shortestTrack: TimeInterval = 30

    init(itemID: UUID? = nil) { self.itemID = itemID }

    mutating func advance(to position: TimeInterval, now: Date = .now) {
        if startedAt == nil { startedAt = now }
        if let lastPosition, position > lastPosition, position - lastPosition <= Self.largestStep {
            seconds += position - lastPosition
        }
        lastPosition = position
    }

    /// Start date, returned only once, when enough was listened to.
    mutating func takeCompletion(duration: TimeInterval?) -> Date? {
        guard !isComplete, let startedAt, let duration, duration >= Self.shortestTrack,
              seconds >= min(duration / 2, 240) else { return nil }
        isComplete = true
        return startedAt
    }
}
