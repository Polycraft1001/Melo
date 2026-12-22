import Foundation
import Observation

/// Artist page. Looks the artist up by name first when its id is unknown.
@MainActor
@Observable
final class ArtistViewModel {
    enum State: Equatable {
 case loading, loaded, failed(String)
    }

    let route: ArtistRoute
    private(set) var state: State = .loading
    private(set) var page: ArtistPage?

    @ObservationIgnored private let source: any MusicSourceService

    init(route: ArtistRoute, source: any MusicSourceService) {
        self.route = route
        self.source = source
    }

    var name: String { page?.artist.name ?? route.name }
    var artworkURL: URL? { page?.artist.artworkURL ?? route.artworkURL }

    func load() async {
        guard page == nil else { return }
 state = .loading
        do {
     let id = try await resolveID()
     page = try await source.artist(id: id)
     state = .loaded
        } catch is CancellationError {
            // The page was closed: `load()` runs again if it comes back.
 } catch {
     state = .failed(MusicSourceError.from(error).errorDescription ?? "")
        }
    }

    private func resolveID() async throws -> String {
        if let id = route.artistID { return id }
        let artists = try await source.search(route.name, category: .artists).items.compactMap { item -> Artist? in
            if case .artist(let artist) = item { artist } else { nil }
        }
 let exact = artists.first {
     $0.name.compare(route.name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
 }
        guard let match = exact ?? artists.first else { throw MusicSourceError.decoding }
        return match.id
    }
}
