import Foundation
import Observation

/// Tracks and artists the user no longer wants in the recommendations.
@MainActor
@Observable
final class RecommendationBlocklist {
    static let shared = RecommendationBlocklist()

    private(set) var trackIDs: Set<String>
    /// Normalized names: many tracks have no artist id.
    private(set) var artists: Set<String>

    @ObservationIgnored private let defaults: UserDefaults
    private static let tracksKey = "recommendations.blockedTracks"
    private static let artistsKey = "recommendations.blockedArtists"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        trackIDs = Set(defaults.stringArray(forKey: Self.tracksKey) ?? [])
        artists = Set(defaults.stringArray(forKey: Self.artistsKey) ?? [])
    }

    var isEmpty: Bool { trackIDs.isEmpty && artists.isEmpty }

    func allows(_ track: Track) -> Bool {
        !trackIDs.contains(track.id) && !artists.contains(Self.key(track.artistName))
    }

    func allows(artist name: String) -> Bool { !artists.contains(Self.key(name)) }

    func block(_ track: Track) {
        trackIDs.insert(track.id)
        save()
    }

    func blockArtist(of track: Track) {
        let key = Self.key(track.artistName)
        guard !key.isEmpty else { return }
        artists.insert(key)
        save()
    }

    func clear() {
        trackIDs = []
        artists = []
        save()
    }

    private func save() {
        defaults.set(trackIDs.sorted(), forKey: Self.tracksKey)
        defaults.set(artists.sorted(), forKey: Self.artistsKey)
    }

    private static func key(_ name: String) -> String {
        TrackMatcher.normalize(HomeViewModel.mainArtist(name))
    }
}
