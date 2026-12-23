import Foundation
import Observation

/// Artists followed by the user and the releases found since they were followed.
@MainActor
@Observable
final class FollowedArtists {
    struct Entry: Codable, Identifiable, Equatable {
        var id: String
        var name: String
        /// Releases already seen: anything else on the artist page is new.
        var knownReleaseIDs: Set<String>
    }

    struct Release: Codable, Identifiable, Equatable {
        var album: Album
        var foundAt: Date
        var id: String { album.id }
    }

    private struct Saved: Codable {
        var entries: [Entry]
        var releases: [Release]
    }

    static let shared = FollowedArtists()
    static let checkInterval: TimeInterval = 6 * 3600
    /// How long a release stays on the home page.
    static let releaseLifetime: TimeInterval = 30 * 24 * 3600

    private(set) var entries: [Entry] = []
    private(set) var releases: [Release] = []

    @ObservationIgnored private let defaults: UserDefaults
    private static let key = "followedArtists"
    private static let checkedAtKey = "followedArtists.checkedAt"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key), let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            entries = saved.entries
            releases = saved.releases
        }
    }

    func isFollowing(_ artistID: String) -> Bool { entries.contains { $0.id == artistID } }

    func toggle(_ page: ArtistPage) {
        let id = page.artist.id
        if isFollowing(id) {
            let known = entries.first { $0.id == id }?.knownReleaseIDs ?? []
            entries.removeAll { $0.id == id }
            releases.removeAll { known.contains($0.id) }
        } else {
            entries.append(Entry(id: id, name: page.artist.name, knownReleaseIDs: Set(Self.albums(of: page).map(\.id))))
        }
        save()
    }

    /// Reads the page of every followed artist, a few times a day at most.
    func refresh(source: any MusicSourceService, now: Date = .now, force: Bool = false) async {
        guard !entries.isEmpty else { return }
        if !force, let last = defaults.object(forKey: Self.checkedAtKey) as? Date,
           now.timeIntervalSince(last) < Self.checkInterval { return }

        var reachedOne = false
        for id in entries.map(\.id) {
            guard let page = try? await source.artist(id: id) else { continue }
            guard !Task.isCancelled else { return }
            reachedOne = true
            add(page, to: id, now: now)
        }
        // Offline: try again at the next opening.
        guard reachedOne else { return }
        releases.removeAll { now.timeIntervalSince($0.foundAt) > Self.releaseLifetime }
        defaults.set(now, forKey: Self.checkedAtKey)
        save()
    }

    private func add(_ page: ArtistPage, to artistID: String, now: Date) {
        // The user may have stopped following during the request.
        guard let index = entries.firstIndex(where: { $0.id == artistID }) else { return }
        for var album in Self.albums(of: page) where entries[index].knownReleaseIDs.insert(album.id).inserted {
            if album.artistName.isEmpty { album.artistName = entries[index].name }
            releases.insert(Release(album: album, foundAt: now), at: 0)
        }
    }

    private func save() {
        defaults.set(try? JSONEncoder().encode(Saved(entries: entries, releases: releases)), forKey: Self.key)
    }

    private static func albums(of page: ArtistPage) -> [Album] {
        page.sections.flatMap(\.items).compactMap { if case .album(let album) = $0 { album } else { nil } }
    }
}
