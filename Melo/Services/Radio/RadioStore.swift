import Foundation
import Observation

/// Favourite stations and chosen country. The `playback.` keys are part of the complete backup.
@MainActor
@Observable
final class RadioStore {
    static let shared = RadioStore()

    private(set) var favorites: [RadioStation] {
        didSet { defaults.set(try? JSONEncoder().encode(favorites), forKey: Self.favoritesKey) }
    }
    /// Empty for every country.
    var countryCode: String { didSet { defaults.set(countryCode, forKey: Self.countryKey) } }

    @ObservationIgnored private let defaults: UserDefaults
    private static let favoritesKey = "playback.radioFavorites"
    private static let countryKey = "playback.radioCountry"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.data(forKey: Self.favoritesKey)
            .flatMap { try? JSONDecoder().decode([RadioStation].self, from: $0) } ?? []
        favorites = saved
        countryCode = defaults.string(forKey: Self.countryKey) ?? Locale.current.region?.identifier ?? "FR"
        RadioRegistry.shared.remember(saved)
    }

    func isFavorite(_ stationID: String) -> Bool { favorites.contains { $0.id == stationID } }
    func isFavorite(_ track: Track) -> Bool { isFavorite(RadioID.unwrap(track.id)) }

    func toggle(_ station: RadioStation) {
        if isFavorite(station.id) {
            favorites.removeAll { $0.id == station.id }
        } else {
            favorites.append(station)
        }
    }

    func toggle(_ track: Track) {
        let id = RadioID.unwrap(track.id)
        if let station = favorites.first(where: { $0.id == id }) ?? RadioRegistry.shared.station(id: id) {
            toggle(station)
        }
    }
}

/// Genre of the directory, with its name on screen.
struct RadioGenre: Hashable, Identifiable, Sendable {
    let tag: String
    var id: String { tag }

    var title: String {
        switch tag {
        case "00s": L("Années 2000")
        case "90s": L("Années 90")
        case "80s": L("Années 80")
        case "classical": L("Classique")
        case "news": L("Infos")
        case "lofi": "Lo-fi"
        case "hip hop": "Hip-hop"
        default: tag.capitalized
        }
    }

    private static let common = ["pop", "rock", "hip hop", "electronic", "techno", "house", "hardstyle", "dance",
                                 "80s", "90s", "00s", "disco", "jazz", "soul", "metal", "reggae", "lofi", "ambient",
                                 "classical", "news"]

    /// Genres that match the theme.
    static func suggestions(for skin: AppSkin) -> [RadioGenre] {
        let tags = switch skin {
        case .vinyl: ["soul", "jazz"]
        case .poster: ["rock", "punk"]
        case .arcade: ["synthwave", "electronic"]
        case .aurora: ["ambient", "chillout"]
        case .hardtekk: ["hardstyle", "techno"]
        case .whitegirl: ["00s", "pop"]
        case .disco: ["disco", "funk"]
        case .lofi: ["lofi", "chillout"]
        }
        return tags.map(RadioGenre.init)
    }

    /// Suggestions of the theme first, then the other genres.
    static func all(for skin: AppSkin) -> [RadioGenre] {
        let first = suggestions(for: skin)
        return first + common.map(RadioGenre.init).filter { !first.contains($0) }
    }
}
