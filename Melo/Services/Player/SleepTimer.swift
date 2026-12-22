import Foundation

/// Sleep timer: pause after a delay, or at the end of the current track.
struct SleepTimer: Equatable, Sendable {
    enum Choice: Hashable, Sendable, Identifiable {
        case minutes(Int)
 case endOfTrack

 var id: String {
     switch self {
     case .minutes(let m): "m\(m)"
     case .endOfTrack: "end"
     }
        }

        static let presets: [Choice] = [.minutes(5), .minutes(15), .minutes(30), .minutes(45), .minutes(60), .endOfTrack]

        var label: String {
     switch self {
     case .minutes(let m) where m >= 60 && m % 60 == 0: String(localized: "\(m / 60) h")
     case .minutes(let m): String(localized: "\(m) min")
     case .endOfTrack: String(localized: "Fin du titre")
     }
        }
    }

    let choice: Choice
    let start: Date

    /// `nil` for "end of track".
    var deadline: Date? {
 if case .minutes(let m) = choice { return start.addingTimeInterval(TimeInterval(m * 60)) }
        return nil
    }

    /// Short text for the menu: "12:04 restantes" or "Fin du titre".
    func remainingText(now: Date = .now) -> String {
        guard let deadline else { return Choice.endOfTrack.label }
        let seconds = max(0, Int(deadline.timeIntervalSince(now).rounded(.up)))
 return String(localized: "\(DurationFormatter.string(from: TimeInterval(seconds))) restantes")
    }
}
