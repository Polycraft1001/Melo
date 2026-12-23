import Foundation

/// Picks what to recommend. Pure logic: the network calls are made by `HomeViewModel`.
///
/// 1. `seeds`: the tracks that best describe the user's current taste, one per artist.
/// 2. The caller reads the radio (similar tracks) of each seed.
/// 3. `rank`: merges the radios, drops known songs and limits the tracks per artist.
enum Recommender {
    struct Play: Sendable {
 let track: Track
        let date: Date
    }

    struct Seed: Sendable, Equatable {
        let track: Track
 let score: Double
    }

    struct Radio: Sendable {
        let seed: Seed
        let tracks: [Track]
    }

    struct Suggestion: Identifiable, Hashable, Sendable {
        let track: Track
        /// Artist of the seed that contributed most, shown as "Proche de X".
 let reason: String
 var id: String { track.id }
    }

    /// A play loses half of its weight every two weeks.
    static let halfLife: TimeInterval = 14 * 24 * 3600
    static let likeWeight = 2.0
    /// Imported playlists count a little, so that recommendations work before the first plays.
    static let playlistWeight = 0.3

    static func seeds(plays: [Play], favorites: [Track], playlistTracks: [Track],
        now: Date = .now, limit: Int = 5) -> [Seed] {
        var scores: [String: Double] = [:]
 var tracks: [String: Track] = [:]
 var order: [String] = []
 func add(_ track: Track, _ weight: Double) {
     if tracks[track.id] == nil {
         tracks[track.id] = track
         order.append(track.id)
     }
     scores[track.id, default: 0] += weight
 }
        for play in plays {
     add(play.track, pow(0.5, max(0, now.timeIntervalSince(play.date)) / halfLife))
        }
        for track in favorites { add(track, likeWeight) }
        for track in playlistTracks { add(track, playlistWeight) }

        // The first position breaks ties, so that the result is stable.
        let ranked = order.enumerated().sorted { a, b in
     let first = scores[a.element] ?? 0, second = scores[b.element] ?? 0
            return first != second ? first > second : a.offset < b.offset
 }
        var artists = Set<String>()
        var result: [Seed] = []
        for (_, id) in ranked where result.count < limit {
     guard let track = tracks[id] else { continue }
     let artist = HomeViewModel.mainArtist(track.artistName).lowercased()
     guard !artist.isEmpty, artists.insert(artist).inserted else { continue }
     result.append(Seed(track: track, score: scores[id] ?? 0))
        }
        return result
    }

    static func rank(_ radios: [Radio], known: [Track], limit: Int = 24, perArtist: Int = 2) -> [Suggestion] {
 let knownIDs = Set(known.map(\.id))
        let knownSongs = Set(known.map(songKey))
        let best = max(radios.map(\.seed.score).max() ?? 1, 0.0001)

 struct Candidate {
     let track: Track
            let order: Int
            var score = 0.0
     var bestPart = 0.0
     var reason = ""
        }
 var candidates: [String: Candidate] = [:]
        for radio in radios {
     // Between 0.5 and 1: the favorite track must not hide the other tastes.
     let weight = 0.5 + 0.5 * radio.seed.score / best
     var seen = Set<String>()
            for (position, track) in radio.tracks.enumerated() where !knownIDs.contains(track.id) {
         let key = songKey(track)
         guard !knownSongs.contains(key), seen.insert(key).inserted else { continue }
  let part = weight / (1 + 0.08 * Double(position))
         var candidate = candidates[key] ?? Candidate(track: track, order: candidates.count)
  candidate.score += part
  if part > candidate.bestPart {
      candidate.bestPart = part
      candidate.reason = HomeViewModel.mainArtist(radio.seed.track.artistName)
  }
         candidates[key] = candidate
     }
        }

 var perArtistCount: [String: Int] = [:]
 var result: [Suggestion] = []
        let ordered = candidates.values.sorted { $0.score != $1.score ? $0.score > $1.score : $0.order < $1.order }
        for candidate in ordered where result.count < limit {
     let artist = HomeViewModel.mainArtist(candidate.track.artistName).lowercased()
     guard perArtistCount[artist, default: 0] < perArtist else { continue }
     perArtistCount[artist, default: 0] += 1
     result.append(Suggestion(track: candidate.track, reason: candidate.reason))
        }
        return result
    }

    /// One suggestion per artist the user has never played, liked or saved.
    static func newArtists(in suggestions: [Suggestion], known: [Track], limit: Int = 10) -> [Track] {
 var seen = Set(known.map { HomeViewModel.mainArtist($0.artistName).lowercased() })
 seen.insert("")
 return suggestions.map(\.track)
     .filter { seen.insert(HomeViewModel.mainArtist($0.artistName).lowercased()).inserted }
            .prefix(limit)
            .map { $0 }
    }

    /// The same song often exists under several YouTube IDs (clip, album version…).
    private static func songKey(_ track: Track) -> String {
 TrackMatcher.normalize(track.title) + "|" + HomeViewModel.mainArtist(track.artistName).lowercased()
    }
}
