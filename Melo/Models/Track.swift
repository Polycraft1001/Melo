import Foundation

/// A playable song or music video.
///
/// `id` is the YouTube video id: it is the only thing needed to resolve a stream URL,
/// so it is also used as the stable identity for favorites, history and playlists.
struct Track: Identifiable, Hashable, Codable, Sendable {
    let id: String
    var title: String
    var artistName: String
    /// Browse id of the artist page, when known (used to open the artist).
    var artistID: String?
    var albumTitle: String?
    var albumID: String?
    var duration: TimeInterval?
    var artworkURL: URL?
    var isExplicit: Bool = false

    /// Duration formatted as `m:ss` or `h:mm:ss`, or `nil` if unknown.
    var formattedDuration: String? {
        duration.map(DurationFormatter.string(from:))
    }

    /// Text used by VoiceOver to read a row in one go.
    var accessibilityDescription: String {
 var parts = [title, artistName]
 if let formattedDuration { parts.append(formattedDuration) }
 return parts.joined(separator: ", ")
    }
}

/// Formats playback durations without allocating a `DateComponentsFormatter` per call.
enum DurationFormatter {
    static func string(from interval: TimeInterval) -> String {
        guard interval.isFinite, interval >= 0 else { return "--:--" }
        let total = Int(interval.rounded(.down))
 let hours = total / 3600
        let minutes = (total % 3600) / 60
 let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
 return String(format: "%d:%02d", minutes, seconds)
    }
}
