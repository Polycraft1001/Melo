import Foundation

/// Finds the music video of a track and the address of its video stream.
///
/// Most YouTube Music songs are "audio" uploads, whose video is only the cover. Their real clip
/// is another video, which has to be searched.
actor ClipFinder {
    static let shared = ClipFinder()

    private let resolver = InnerTubeStreamResolver()
    /// Clip of each track already searched. An empty string means that there is none.
    private var found: [String: String] = [:]

    /// HLS address of the clip, or `nil` when the track has none.
    func manifest(for track: Track, source: any MusicSourceService) async throws -> URL? {
        guard track.isDownloadable, let id = try await clipID(for: track, source: source) else { return nil }
        return try await resolver.videoManifest(trackID: id)
    }

    private func clipID(for track: Track, source: any MusicSourceService) async throws -> String? {
        if ClipMatcher.isVideo(track) { return track.id }
        if let known = found[track.id] { return known.isEmpty ? nil : known }
        let result = try await source.search("\(track.artistName) \(track.title)", category: .videos)
        let videos = result.items.compactMap { item -> Track? in
            if case .track(let video) = item { video } else { nil }
        }
        let clip = ClipMatcher.best(videos, for: track)
        found[track.id] = clip?.id ?? ""
        return clip?.id
    }
}

/// Chooses the clip of a song among search results. Pure rules, unit-tested.
enum ClipMatcher {
    static let minimumScore = 0.7
    /// Beyond this difference in length, the picture would not follow the song at all.
    static let maximumGap: TimeInterval = 30

    /// Versions that are refused, unless the song itself is one of them.
    private static let otherVersions: Set<String> = [
        "live", "cover", "karaoke", "remix", "reaction", "instrumental", "nightcore", "slowed", "sped",
        "lyrics", "lyric", "paroles", "audio", "visualizer",
    ]

    /// Covers of songs are square images of Google's servers; those of videos come from `ytimg.com`.
    static func isVideo(_ track: Track) -> Bool {
        track.artworkURL?.host?.lowercased().hasSuffix("ytimg.com") == true
    }

    static func best(_ videos: [Track], for song: Track) -> Track? {
        let wanted = ImportedTrack(title: withoutBrackets(song.title), artist: song.artistName, duration: song.duration)
        let allowed = words(of: song.title)
        let scored = videos.prefix(10).compactMap { video -> (video: Track, score: Double)? in
            if let a = video.duration, let b = song.duration, abs(a - b) > maximumGap { return nil }
            guard words(of: video.title).intersection(otherVersions).isSubset(of: allowed) else { return nil }
            var candidate = video
            candidate.title = withoutBrackets(video.title)
            let score = TrackMatcher.score(candidate, for: wanted)
            return score >= minimumScore ? (video, score) : nil
        }
        return scored.max { $0.score < $1.score }?.video
    }

    /// "Title (Official Video) [4K]" → "Title".
    static func withoutBrackets(_ title: String) -> String {
        let short = title
            .replacingOccurrences(of: #"\s*[\(\[][^\)\]]*[\)\]]"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        return short.isEmpty ? title : short
    }

    private static func words(of title: String) -> Set<String> {
        Set(title.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted))
    }
}

extension InnerTubeStreamResolver {
    /// Master playlist (picture and sound). The music itself only uses its audio part: see `resolve`.
    func videoManifest(trackID: String) async throws -> URL {
        do {
            return try await manifest(trackID: trackID, visitorData: try await visitor.value())
        } catch MusicSourceError.streamUnavailable(.extractionFailed) {
            return try await manifest(trackID: trackID, visitorData: try await visitor.refresh())
        }
    }

    private func manifest(trackID: String, visitorData: String) async throws -> URL {
        let body: [String: Any] = [
            "videoId": trackID,
            "contentCheckOk": true,
            "racyCheckOk": true,
            "context": ["client": [
                "clientName": client.name, "clientVersion": client.version,
                "deviceMake": client.deviceMake, "deviceModel": client.deviceModel,
                "osName": client.osName, "osVersion": client.osVersion,
                "hl": InnerTubeClient.Configuration.preferredLanguage,
                "gl": Locale.current.region?.identifier ?? "FR",
                "visitorData": visitorData,
            ]],
        ]
        var request = URLRequest(url: Self.playerURL, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(client.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(client.numericID, forHTTPHeaderField: "X-YouTube-Client-Name")
        request.setValue(client.version, forHTTPHeaderField: "X-YouTube-Client-Version")
        request.setValue(visitorData, forHTTPHeaderField: "X-Goog-Visitor-Id")
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw MusicSourceError.httpStatus(http.statusCode)
        }
        return try Self.parsePlayerResponse(data).hlsManifestURL
    }
}
