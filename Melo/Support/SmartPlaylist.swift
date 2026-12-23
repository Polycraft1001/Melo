import Foundation

/// Playlists computed from the library, always up to date.
enum SmartPlaylist: String, CaseIterable, Identifiable {
    case mostPlayed, neverPlayed, likedThisMonth

    static let limit = 100
    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .mostPlayed: "Les plus écoutés"
        case .neverPlayed: "Jamais écoutés"
        case .likedThisMonth: "Likés ce mois-ci"
        }
    }

    var symbol: String {
        switch self {
        case .mostPlayed: "flame.fill"
        case .neverPlayed: "sparkles"
        case .likedThisMonth: "calendar"
        }
    }

    @MainActor
    func tracks(in library: LibraryRepository, now: Date = .now, calendar: Calendar = .current) -> [Track] {
        switch self {
        case .mostPlayed:
            return ListeningRecap.make(library.plays(since: nil), period: .all, now: now, calendar: calendar,
                                       limit: Self.limit).topTracks.map(\.item)
        case .neverPlayed:
            var seen = Set(library.plays(since: nil).map(\.track.id))
            let saved = library.favorites.map(\.track) + library.playlists.flatMap(\.tracks)
            return saved.filter { seen.insert($0.id).inserted }
        case .likedThisMonth:
            guard let start = calendar.dateInterval(of: .month, for: now)?.start else { return [] }
            return library.favorites.filter { $0.addedAt >= start }.map(\.track)
        }
    }
}
