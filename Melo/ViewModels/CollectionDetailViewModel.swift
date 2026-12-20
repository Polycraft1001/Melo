import Foundation
import Observation

/// Remote album or playlist page (loaded from the music source).
@MainActor
@Observable
final class CollectionDetailViewModel {
    enum Kind: Hashable {
 case album(Album)
        case playlist(Playlist)
    }

    enum State: Equatable {
 case loading, loaded, failed(String)
    }

    let kind: Kind
    private(set) var state: State = .loading
    private(set) var title: String
    private(set) var subtitle: String
    private(set) var artworkURL: URL?
    private(set) var tracks: [Track] = []
    private(set) var detail: String?

    @ObservationIgnored private let source: any MusicSourceService

    init(kind: Kind, source: any MusicSourceService) {
 self.kind = kind
        self.source = source
 switch kind {
        case .album(let album):
     title = album.title
     subtitle = album.artistName
     artworkURL = album.artworkURL
        case .playlist(let playlist):
     title = playlist.title
     subtitle = playlist.author ?? ""
     artworkURL = playlist.artworkURL
 }
    }

    var totalDurationText: String? {
 let total = tracks.compactMap(\.duration).reduce(0, +)
 guard total > 0 else { return nil }
 let minutes = Int(total / 60)
        return minutes >= 60
     ? String(localized: "\(minutes / 60) h \(minutes % 60) min")
     : String(localized: "\(minutes) min")
    }

    func load() async {
 guard state != .loaded else { return }
        state = .loading
 do {
     switch kind {
     case .album(let album):
  let full = try await source.album(id: album.id)
  apply(title: full.title, subtitle: full.artistName, artwork: full.artworkURL ?? album.artworkURL,
 tracks: full.tracks ?? [],
 detail: [String(localized: "Album"), full.year].compactMap { $0 }.joined(separator: " · "))
     case .playlist(let playlist):
  let full = try await source.playlist(id: playlist.id)
  apply(title: full.title, subtitle: full.author ?? "", artwork: full.artworkURL ?? playlist.artworkURL,
        tracks: full.tracks ?? [], detail: String(localized: "Playlist"))
     }
     state = .loaded
 } catch {
     state = .failed(MusicSourceError.from(error).errorDescription ?? "")
        }
    }

    private func apply(title: String, subtitle: String, artwork: URL?, tracks: [Track], detail: String) {
 self.title = title.isEmpty ? self.title : title
 self.subtitle = subtitle.isEmpty ? self.subtitle : subtitle
 self.artworkURL = artwork
 self.tracks = tracks
        self.detail = detail
    }
}
