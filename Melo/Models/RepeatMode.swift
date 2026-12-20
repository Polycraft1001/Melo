import Foundation

/// Repeat behaviour of the playback queue.
enum RepeatMode: String, CaseIterable, Codable, Sendable {
    case off
    case all
    case one

    /// Order used by the repeat button: off → all → one → off.
    var next: RepeatMode {
        switch self {
 case .off: .all
        case .all: .one
 case .one: .off
        }
    }

    var systemImage: String {
 self == .one ? "repeat.1" : "repeat"
    }

    var accessibilityLabel: LocalizedStringResource {
        switch self {
        case .off: "Répétition désactivée"
 case .all: "Répéter la file"
        case .one: "Répéter le titre"
        }
    }
}
