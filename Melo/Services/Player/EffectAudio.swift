import Foundation

/// Makes a streamed track usable by the equalizer and the booster.
///
/// iOS never calls an audio tap for HLS. YouTube's audio playlist is made of "packed audio" segments
/// (an ID3 tag, then AAC frames with ADTS headers): without the tags, the segments put end to end
/// are a plain `.aac` file, which AVPlayer plays through a tap.
///
/// Files stay in the caches folder, limited in size. Encrypted, live or other kinds of playlists are
/// refused: the player then keeps the normal stream, without effects.
actor EffectAudio {
    static let shared = EffectAudio()

    enum Failure: Error, Equatable {
        case unsupportedPlaylist, unsupportedSegment, badResponse
    }

    private let folder: URL
    private let session: URLSession
    private var running: [String: Task<URL, any Error>] = [:]

    static let parallelRequests = 6
    static let maxDuration: TimeInterval = 2 * 60 * 60
    static let maxCacheSize = 300 * 1_024 * 1_024

    init(folder: URL = URL.cachesDirectory.appending(path: "EffectAudio"), session: URLSession = .shared) {
        self.folder = folder
        self.session = session
    }

    // MARK: - Files

    static func isHLS(_ stream: StreamInfo) -> Bool {
        ["m3u8", "movpkg"].contains(stream.url.pathExtension.lowercased())
            || stream.mimeType?.lowercased().contains("mpegurl") == true
    }

    nonisolated func cachedFile(for trackID: String) -> URL? {
        let url = destination(for: trackID)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    nonisolated func remove(_ trackID: String) {
        try? FileManager.default.removeItem(at: destination(for: trackID))
    }

    nonisolated private func destination(for trackID: String) -> URL {
        // Identifiers of a personal server can hold any character.
        let name = trackID.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "track"
        return folder.appending(path: name.replacingOccurrences(of: "%", with: "_") + ".aac")
    }

    /// Waits for the whole file. `nil` when `stream` is not HLS.
    func file(for stream: StreamInfo) async throws -> StreamInfo? {
        guard Self.isHLS(stream) else { return nil }
        let url = try await begin(stream).value
        return Self.info(url, from: stream)
    }

    /// `nil` when the file is not ready in time or cannot be made. The download goes on after the limit.
    func file(for stream: StreamInfo, within limit: Duration) async throws -> StreamInfo? {
        guard Self.isHLS(stream) else { return nil }
        begin(stream)
        let deadline = ContinuousClock.now + limit
        while ContinuousClock.now < deadline {
            if let url = cachedFile(for: stream.trackID) { return Self.info(url, from: stream) }
            guard running[stream.trackID] != nil else { return nil }
            try await Task.sleep(for: .milliseconds(100))
        }
        return nil
    }

    /// Cancels the downloads of tracks that were skipped.
    func keepOnly(_ trackID: String) {
        for (id, task) in running where id != trackID { task.cancel() }
    }

    private static func info(_ url: URL, from stream: StreamInfo) -> StreamInfo {
        StreamInfo(trackID: stream.trackID, url: url, expiresAt: .distantFuture, loudnessDB: stream.loudnessDB)
    }

    @discardableResult
    private func begin(_ stream: StreamInfo) -> Task<URL, any Error> {
        let id = stream.trackID
        if let task = running[id] { return task }
        let target = destination(for: id)
        let task = Task<URL, any Error> {
            defer { running[id] = nil }
            if FileManager.default.fileExists(atPath: target.path) { return target }
            try await Self.download(stream.url, to: target, session: session)
            Self.prune(folder, keeping: target)
            return target
        }
        running[id] = task
        return task
    }

    // MARK: - Download

    private static func download(_ playlist: URL, to destination: URL, session: URLSession) async throws {
        let text = String(decoding: try await get(playlist, session: session), as: UTF8.self)
        let addresses = try segments(in: text, baseURL: playlist)

        let files = FileManager.default
        try files.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        let partial = destination.appendingPathExtension("\(UUID().uuidString).part")
        guard files.createFile(atPath: partial.path, contents: nil) else { throw CocoaError(.fileWriteUnknown) }
        defer { try? files.removeItem(at: partial) }   // already moved when everything went well
        let handle = try FileHandle(forWritingTo: partial)
        defer { try? handle.close() }

        try await withThrowingTaskGroup(of: (Int, Data).self) { group in
            var next = 0
            var written = 0
            var waiting: [Int: Data] = [:]
            while next < min(parallelRequests, addresses.count) {
                let index = next
                group.addTask { (index, try await audio(of: addresses[index], session: session)) }
                next += 1
            }
            while let (index, data) = try await group.next() {
                waiting[index] = data
                // Written in order, whatever the order of arrival.
                while let ready = waiting.removeValue(forKey: written) {
                    try handle.write(contentsOf: ready)
                    written += 1
                }
                if next < addresses.count {
                    let index = next
                    group.addTask { (index, try await audio(of: addresses[index], session: session)) }
                    next += 1
                }
            }
        }
        try Task.checkCancellation()
        try files.moveItem(at: partial, to: destination)
    }

    private static func audio(of segment: URL, session: URLSession) async throws -> Data {
        do {
            let data = try await get(segment, session: session)
            return try adtsFrames(in: data)
        } catch Failure.unsupportedSegment {
            throw Failure.unsupportedSegment
        } catch {
            // One more try: a single lost segment must not waste the whole track.
            try Task.checkCancellation()
            let data = try await get(segment, session: session)
            return try adtsFrames(in: data)
        }
    }

    private static func get(_ url: URL, session: URLSession) async throws -> Data {
        let (data, response) = try await session.data(for: URLRequest(url: url, timeoutInterval: 15))
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { throw Failure.badResponse }
        return data
    }

    /// Removes the oldest files above the size limit.
    private static func prune(_ folder: URL, keeping current: URL) {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .contentModificationDateKey]
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys))) ?? []
        var entries: [(url: URL, size: Int, date: Date)] = []
        for url in files where url.pathExtension == "aac" {
            let values = try? url.resourceValues(forKeys: keys)
            entries.append((url, values?.fileSize ?? 0, values?.contentModificationDate ?? .distantPast))
        }
        var total = entries.reduce(0) { $0 + $1.size }
        for entry in entries.sorted(by: { $0.date < $1.date }) where total > maxCacheSize {
            guard entry.url.lastPathComponent != current.lastPathComponent else { continue }
            try? FileManager.default.removeItem(at: entry.url)
            total -= entry.size
        }
    }

    // MARK: - Parsing (pure, unit-tested)

    /// Addresses of the segments of a complete, unencrypted audio playlist.
    static func segments(in playlist: String, baseURL: URL) throws -> [URL] {
        let lines = playlist.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        let refused = ["#EXT-X-KEY", "#EXT-X-MAP", "#EXT-X-BYTERANGE", "#EXT-X-STREAM-INF"]
        guard lines.first == "#EXTM3U", lines.contains("#EXT-X-ENDLIST"),
              !lines.contains(where: { line in refused.contains { line.hasPrefix($0) } }) else {
            throw Failure.unsupportedPlaylist
        }
        var duration: TimeInterval = 0
        var urls: [URL] = []
        for line in lines {
            if line.hasPrefix("#EXTINF:") {
                duration += Double(String(line.dropFirst(8).prefix { $0 != "," })) ?? 0
            } else if !line.isEmpty, !line.hasPrefix("#") {
                guard let url = URL(string: line, relativeTo: baseURL)?.absoluteURL, url.scheme == "https" else {
                    throw Failure.unsupportedPlaylist
                }
                urls.append(url)
            }
        }
        guard !urls.isEmpty, duration <= maxDuration else { throw Failure.unsupportedPlaylist }
        return urls
    }

    /// A segment without its ID3 tags. Throws when what follows is not AAC in ADTS.
    static func adtsFrames(in segment: Data) throws -> Data {
        let bytes = [UInt8](segment)
        var start = 0
        while bytes.count >= start + 10, bytes[start] == 0x49, bytes[start + 1] == 0x44, bytes[start + 2] == 0x33 {
            // The size uses 7 bits per byte and does not count the header, nor the optional footer.
            var size = 0
            for byte in bytes[(start + 6)..<(start + 10)] { size = (size << 7) | Int(byte & 0x7F) }
            let hasFooter = bytes[start + 5] & 0x10 != 0
            start += 10 + size + (hasFooter ? 10 : 0)
        }
        guard bytes.count >= start + 7, bytes[start] == 0xFF, bytes[start + 1] & 0xF6 == 0xF0 else {
            throw Failure.unsupportedSegment
        }
        return Data(bytes[start...])
    }
}
