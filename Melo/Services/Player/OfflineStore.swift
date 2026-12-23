import AVFoundation
import Foundation
import Network
import Observation

/// Offline mode: downloads the HLS audio of chosen tracks with `AVAssetDownloadURLSession`
/// (Apple's API for HLS; it keeps working in the background) and plays the local copy.
///
/// Stored in a `.movpkg` bundle per track, managed by the system. The map trackID → bundle path
/// is kept in UserDefaults (relative to the home directory, which changes between app updates).
@MainActor
@Observable
final class OfflineStore: NSObject {
    enum State: Equatable {
        case none
        case queued
        case downloading(Double)
        case downloaded
        case failed

        var isInProgress: Bool {
            switch self {
            case .queued, .downloading: true
            case .none, .downloaded, .failed: false
            }
        }
    }

    private(set) var states: [String: State] = [:]
    /// Title, artist and artwork of requested tracks, for the downloads screen.
    /// Tracks downloaded before this was stored are missing.
    private(set) var tracks: [String: Track] = [:]
    /// Downloads wait for Wi-Fi when true.
    var wifiOnly = false {
        didSet {
            defaults.set(wifiOnly, forKey: Self.wifiOnlyKey)
            networkConditionsChanged()
        }
    }
    /// Assumed true until the first network update.
    private(set) var isOnWiFi = true

    var canDownload: Bool { !wifiOnly || isOnWiFi }

    @ObservationIgnored private let source: any MusicSourceService
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var session: AVAssetDownloadURLSession?
    @ObservationIgnored private var monitor: NWPathMonitor?
    @ObservationIgnored private var tasks: [String: AVAssetDownloadTask] = [:]
    /// Tasks cancelled by `remove`: their last callbacks must not bring the track back.
    @ObservationIgnored private var removedTaskIDs: Set<Int> = []
    @ObservationIgnored private var pending: [Track] = []
    @ObservationIgnored private var resolving = false
    /// Downloads in parallel: few, to stay discreet with YouTube.
    static let maxConcurrent = 2
    private static let key = "offline.paths"
    static let loudnessKey = "offline.loudness"
    static let wifiOnlyKey = "offline.wifiOnly"
    private static let tracksKey = "offline.tracks"

    init(source: any MusicSourceService, defaults: UserDefaults = .standard, startSession: Bool = true) {
        self.source = source
        self.defaults = defaults
        super.init()
        wifiOnly = defaults.bool(forKey: Self.wifiOnlyKey)
        for (id, _) in storedPaths where localURL(for: id) != nil { states[id] = .downloaded }
        if let data = defaults.data(forKey: Self.tracksKey),
           let saved = try? JSONDecoder().decode([String: Track].self, from: data) {
            tracks = saved.filter { states[$0.key] == .downloaded }
        }
        if startSession {
            let configuration = URLSessionConfiguration.background(withIdentifier: "org.francestudent.melo.offline")
            session = AVAssetDownloadURLSession(configuration: configuration, assetDownloadDelegate: self, delegateQueue: .main)
            startMonitoringNetwork()
        }
    }

    // MARK: - Queries

    func state(of trackID: String) -> State { states[trackID] ?? .none }

    var downloadedIDs: [String] { states.filter { $0.value == .downloaded }.map(\.key) }

    /// Local playable copy, if downloaded and still on disk.
    func localURL(for trackID: String) -> URL? {
        guard let relative = storedPaths[trackID] else { return nil }
        let url = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(relative)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Loudness saved with the download, so the volume is normalised offline too.
    /// Nil for tracks downloaded before this value was stored.
    func loudnessDB(for trackID: String) -> Double? { storedLoudness[trackID] }

    /// Total size on disk.
    func diskUsage() -> Int64 {
        storedPaths.keys.compactMap(localURL(for:)).reduce(0) { $0 + Self.size(of: $1) }
    }

    /// Size of each download, measured off the main thread.
    func downloadSizes() async -> [String: Int64] {
        var urls: [String: URL] = [:]
        for id in storedPaths.keys { urls[id] = localURL(for: id) }
        let found = urls
        return await Task.detached(priority: .utility) {
            found.mapValues { OfflineStore.size(of: $0) }
        }.value
    }

    // MARK: - Commands

    func download(_ tracks: [Track]) {
        for track in tracks where state(of: track.id) != .downloaded && !state(of: track.id).isInProgress {
            states[track.id] = .queued
            self.tracks[track.id] = track
            pending.append(track)
        }
        saveTracks()
        startNext()
    }

    /// Stops the downloads in progress among `trackIDs`. Finished ones are kept.
    func cancel(_ trackIDs: [String]) {
        remove(trackIDs.filter { state(of: $0).isInProgress })
    }

    func remove(_ trackIDs: [String]) {
        guard !trackIDs.isEmpty else { return }
        var paths = storedPaths
        var loudness = storedLoudness
        for id in trackIDs {
            if let task = tasks[id] {
                removedTaskIDs.insert(task.taskIdentifier)
                task.cancel()
            }
            tasks[id] = nil
            pending.removeAll { $0.id == id }
            if let url = localURL(for: id) { try? FileManager.default.removeItem(at: url) }
            paths[id] = nil
            loudness[id] = nil
            states[id] = nil
            tracks[id] = nil
        }
        storedPaths = paths
        storedLoudness = loudness
        saveTracks()
    }

    func removeAll() { remove(Array(Set(storedPaths.keys).union(states.keys))) }

    // MARK: - Network

    private func startMonitoringNetwork() {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let onWiFi = path.usesInterfaceType(.wifi) || path.usesInterfaceType(.wiredEthernet)
            Task { @MainActor in
                guard let self, self.isOnWiFi != onWiFi else { return }
                self.isOnWiFi = onWiFi
                self.networkConditionsChanged()
            }
        }
        monitor.start(queue: .main)
        self.monitor = monitor
    }

    private func networkConditionsChanged() {
        for task in tasks.values {
            if canDownload { task.resume() } else { task.suspend() }
        }
        startNext()
    }

    // MARK: - Private

    private var storedPaths: [String: String] {
        get { defaults.dictionary(forKey: Self.key) as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: Self.key) }
    }

    private var storedLoudness: [String: Double] {
        get { defaults.dictionary(forKey: Self.loudnessKey) as? [String: Double] ?? [:] }
        set { defaults.set(newValue, forKey: Self.loudnessKey) }
    }

    private func saveTracks() {
        defaults.set(try? JSONEncoder().encode(tracks), forKey: Self.tracksKey)
    }

    private func startNext() {
        guard let session, canDownload, !resolving, tasks.count < Self.maxConcurrent, !pending.isEmpty else { return }
        let track = pending.removeFirst()
        resolving = true
        Task {
            defer { resolving = false; startNext() }
            do {
                let stream = try await source.stream(for: track.id, forceRefresh: false)
                // Removed while its stream was being resolved.
                guard state(of: track.id) == .queued else { return }
                // Removed then requested again meanwhile: a single download is enough.
                pending.removeAll { $0.id == track.id }
                let asset = AVURLAsset(url: stream.url, options: [AVURLAssetAllowsCellularAccessKey: !wifiOnly])
                guard let task = session.makeAssetDownloadTask(asset: asset, assetTitle: "\(track.artistName) - \(track.title)",
                                                               assetArtworkData: nil, options: nil) else {
                    states[track.id] = .failed
                    return
                }
                storedLoudness[track.id] = stream.loudnessDB
                task.taskDescription = track.id
                tasks[track.id] = task
                states[track.id] = .downloading(0)
                // Wi-Fi lost meanwhile: `networkConditionsChanged` resumes it later.
                if canDownload { task.resume() }
            } catch {
                if state(of: track.id) == .queued { states[track.id] = .failed }
            }
        }
    }

    fileprivate func finished(trackID: String, taskID: Int, location: URL) {
        // A cancelled download can still deliver a partial file.
        guard !removedTaskIDs.contains(taskID) else {
            try? FileManager.default.removeItem(at: location)
            return
        }
        // Stored relative to the home directory: the container path changes after updates.
        let home = NSHomeDirectory()
        let relative = location.path.hasPrefix(home) ? String(location.path.dropFirst(home.count + 1)) : location.path
        var paths = storedPaths
        paths[trackID] = relative
        storedPaths = paths
        states[trackID] = .downloaded
    }

    fileprivate func completed(trackID: String, taskID: Int, error: (any Error)?) {
        // Removed by the user: not a failure, and `tasks` may already hold a newer download.
        if removedTaskIDs.remove(taskID) != nil {
            startNext()
            return
        }
        tasks[trackID] = nil
        if error != nil, states[trackID] != .downloaded { states[trackID] = .failed }
        startNext()
    }

    fileprivate func progress(trackID: String, taskID: Int, value: Double) {
        guard !removedTaskIDs.contains(taskID) else { return }
        if states[trackID] != .downloaded { states[trackID] = .downloading(value) }
    }

    nonisolated static func size(of url: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        var total: Int64 = 0
        for case let file as URL in enumerator {
            total += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return total
    }
}

extension OfflineStore: AVAssetDownloadDelegate {
    nonisolated func urlSession(_ session: URLSession, assetDownloadTask: AVAssetDownloadTask, didFinishDownloadingTo location: URL) {
        guard let id = assetDownloadTask.taskDescription else { return }
        let taskID = assetDownloadTask.taskIdentifier
        MainActor.assumeIsolated { finished(trackID: id, taskID: taskID, location: location) }
    }

    nonisolated func urlSession(_ session: URLSession, assetDownloadTask: AVAssetDownloadTask,
                                didLoad timeRange: CMTimeRange, totalTimeRangesLoaded loadedTimeRanges: [NSValue],
                                timeRangeExpectedToLoad: CMTimeRange) {
        guard let id = assetDownloadTask.taskDescription else { return }
        let taskID = assetDownloadTask.taskIdentifier
        let loaded = loadedTimeRanges.map { $0.timeRangeValue.duration.seconds }.reduce(0, +)
        let expected = timeRangeExpectedToLoad.duration.seconds
        guard expected > 0 else { return }
        MainActor.assumeIsolated { progress(trackID: id, taskID: taskID, value: min(1, loaded / expected)) }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        guard let id = task.taskDescription else { return }
        let taskID = task.taskIdentifier
        MainActor.assumeIsolated { completed(trackID: id, taskID: taskID, error: error) }
    }
}
