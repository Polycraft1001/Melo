import Foundation

/// Keeps the queue and the position between launches.
///
/// The queue goes to a file, written off the main thread when it changes. The position changes
/// all the time, so it is stored apart, with the queue item it belongs to.
@MainActor
final class PlaybackSessionStore {
    private let url: URL
    private let defaults: UserDefaults
    /// Serial: the last save always wins.
    private let io = DispatchQueue(label: "org.francestudent.melo.session", qos: .utility)
    private static let positionKey = "session.position"

    init(directory: URL = .applicationSupportDirectory, defaults: UserDefaults = .standard) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appending(path: "playback-session.json")
        self.defaults = defaults
    }

    func save(_ queue: PlaybackQueue) {
        let url = url
        io.async { try? JSONEncoder().encode(queue).write(to: url, options: .atomic) }
    }

    func savePosition(_ position: TimeInterval, of itemID: UUID) {
        defaults.set([itemID.uuidString: position], forKey: Self.positionKey)
    }

    func load() -> (queue: PlaybackQueue, position: TimeInterval)? {
        let url = url
        let data = io.sync { try? Data(contentsOf: url) }
        guard let data, let queue = try? JSONDecoder().decode(PlaybackQueue.self, from: data),
              queue.isConsistent, let item = queue.currentItem else { return nil }
        let positions = defaults.dictionary(forKey: Self.positionKey) as? [String: Double]
        return (queue, positions?[item.id.uuidString] ?? 0)
    }

    func clear() {
        let url = url
        io.async { try? FileManager.default.removeItem(at: url) }
        defaults.removeObject(forKey: Self.positionKey)
    }
}
