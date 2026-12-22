import AVFoundation
import Foundation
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
    }

    private(set) var states: [String: State] = [:]

    @ObservationIgnored private let source: any MusicSourceService
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var session: AVAssetDownloadURLSession?
    @ObservationIgnored private var tasks: [String: AVAssetDownloadTask] = [:]
    @ObservationIgnored private var pending: [Track] = []
    @ObservationIgnored private var resolving = false
    /// Downloads in parallel: few, to stay discreet with YouTube.
    static let maxConcurrent = 2
    private static let key = "offline.paths"

    init(source: any MusicSourceService, defaults: UserDefaults = .standard, startSession: Bool = true) {
        self.source = source
 self.defaults = defaults
        super.init()
 for (id, _) in storedPaths where localURL(for: id) != nil { states[id] = .downloaded }
 if startSession {
     let configuration = URLSessionConfiguration.background(withIdentifier: "org.francestudent.melo.offline")
     session = AVAssetDownloadURLSession(configuration: configuration, assetDownloadDelegate: self, delegateQueue: .main)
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

    /// Total size on disk.
    func diskUsage() -> Int64 {
 storedPaths.keys.compactMap(localURL(for:)).reduce(0) { $0 + Self.size(of: $1) }
    }

    // MARK: - Commands

    func download(_ tracks: [Track]) {
 for track in tracks where ![.downloaded, .queued].contains(state(of: track.id)) {
     if case .downloading = state(of: track.id) { continue }
     states[track.id] = .queued
     pending.append(track)
 }
 startNext()
    }

    func remove(_ trackIDs: [String]) {
 var paths = storedPaths
 for id in trackIDs {
     tasks[id]?.cancel()
     tasks[id] = nil
     pending.removeAll { $0.id == id }
     if let url = localURL(for: id) { try? FileManager.default.removeItem(at: url) }
     paths[id] = nil
     states[id] = nil
        }
 storedPaths = paths
    }

    func removeAll() { remove(Array(Set(storedPaths.keys).union(states.keys))) }

    // MARK: - Private

    private var storedPaths: [String: String] {
 get { defaults.dictionary(forKey: Self.key) as? [String: String] ?? [:] }
 set { defaults.set(newValue, forKey: Self.key) }
    }

    private func startNext() {
 guard let session, !resolving, tasks.count < Self.maxConcurrent, !pending.isEmpty else { return }
        let track = pending.removeFirst()
 resolving = true
 Task {
     defer { resolving = false; startNext() }
     do {
  let stream = try await source.stream(for: track.id, forceRefresh: false)
  let asset = AVURLAsset(url: stream.url)
  guard let task = session.makeAssetDownloadTask(asset: asset, assetTitle: "\(track.artistName) - \(track.title)",
     assetArtworkData: nil, options: nil) else {
      states[track.id] = .failed
      return
  }
  task.taskDescription = track.id
  tasks[track.id] = task
  states[track.id] = .downloading(0)
  task.resume()
     } catch {
  states[track.id] = .failed
     }
 }
    }

    fileprivate func finished(trackID: String, location: URL) {
 // Stored relative to the home directory: the container path changes after updates.
        let home = NSHomeDirectory()
        let relative = location.path.hasPrefix(home) ? String(location.path.dropFirst(home.count + 1)) : location.path
 var paths = storedPaths
        paths[trackID] = relative
        storedPaths = paths
        states[trackID] = .downloaded
    }

    fileprivate func completed(trackID: String, error: (any Error)?) {
 tasks[trackID] = nil
 if error != nil, states[trackID] != .downloaded { states[trackID] = .failed }
        startNext()
    }

    fileprivate func progress(trackID: String, value: Double) {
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
        MainActor.assumeIsolated { finished(trackID: id, location: location) }
    }

    nonisolated func urlSession(_ session: URLSession, assetDownloadTask: AVAssetDownloadTask,
       didLoad timeRange: CMTimeRange, totalTimeRangesLoaded loadedTimeRanges: [NSValue],
       timeRangeExpectedToLoad: CMTimeRange) {
 guard let id = assetDownloadTask.taskDescription else { return }
        let loaded = loadedTimeRanges.map { $0.timeRangeValue.duration.seconds }.reduce(0, +)
        let expected = timeRangeExpectedToLoad.duration.seconds
        guard expected > 0 else { return }
        MainActor.assumeIsolated { progress(trackID: id, value: min(1, loaded / expected)) }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
 guard let id = task.taskDescription else { return }
        MainActor.assumeIsolated { completed(trackID: id, error: error) }
    }
}
