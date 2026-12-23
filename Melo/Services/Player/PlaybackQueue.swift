import Foundation

/// A track placed in the queue. The same song can be queued twice,
/// so the queue uses its own identity instead of the track id.
struct QueueItem: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let track: Track

    init(_ track: Track, id: UUID = UUID()) {
        self.id = id
        self.track = track
    }
}

/// Items taken out of the queue and where they were, to undo the removal.
struct QueueRemoval: Equatable, Sendable {
    struct Entry: Equatable, Sendable {
        let item: QueueItem
        let index: Int
        let originalIndex: Int
    }

    let id = UUID()
    /// In queue order.
    let entries: [Entry]
}

/// Pure value-type playback queue: order, current position, shuffle and repeat.
///
/// No AVFoundation here, so every rule is unit-tested (`PlaybackQueueTests`).
struct PlaybackQueue: Codable, Sendable {
    /// Items in play order (the shuffled order when shuffle is on).
    private(set) var items: [QueueItem] = []
    /// Order before shuffling, restored when shuffle is turned off.
    private var originalOrder: [QueueItem] = []
    private(set) var currentIndex: Int?
    private(set) var isShuffled = false
    var repeatMode: RepeatMode = .off

    var isEmpty: Bool { items.isEmpty }
    var currentItem: QueueItem? { currentIndex.map { items[$0] } }
    var current: Track? { currentItem?.track }

    /// False if a saved queue was damaged: its index would crash.
    var isConsistent: Bool {
        guard let currentIndex else { return items.isEmpty }
        return items.indices.contains(currentIndex) && originalOrder.count == items.count
    }

    /// Items after the current one, as shown in the "Up next" list.
    var upcoming: [QueueItem] {
        guard let currentIndex else { return items }
        return Array(items[(currentIndex + 1)...])
    }

    var hasNext: Bool { nextIndex(automatic: false) != nil }

    /// Track that will play when the current one ends (used to prefetch its stream URL).
    var nextTrack: Track? { nextIndex(automatic: true).map { items[$0].track } }

    // MARK: - Building

    mutating func replace(with tracks: [Track], startAt index: Int = 0, shuffled: Bool = false) {
        var generator = SystemRandomNumberGenerator()
        replace(with: tracks, startAt: index, shuffled: shuffled, using: &generator)
    }

    mutating func replace(with tracks: [Track], startAt index: Int, shuffled: Bool,
                          using generator: inout some RandomNumberGenerator) {
        items = tracks.map { QueueItem($0) }
        originalOrder = items
        isShuffled = false
        currentIndex = items.isEmpty ? nil : min(max(index, 0), items.count - 1)
        if shuffled { shuffle(using: &generator) }
    }

    /// Inserts tracks right after the current one ("Lire ensuite").
    mutating func playNext(_ tracks: [Track]) {
        guard let currentIndex else { append(tracks); return }
        let newItems = tracks.map { QueueItem($0) }
        guard !newItems.isEmpty else { return }

        let currentID = items[currentIndex].id
        items.insert(contentsOf: newItems, at: currentIndex + 1)
        if isShuffled {
            let position = originalOrder.firstIndex { $0.id == currentID }.map { $0 + 1 } ?? originalOrder.endIndex
            originalOrder.insert(contentsOf: newItems, at: position)
        } else {
            originalOrder = items
        }
    }

    /// Adds tracks at the end ("Ajouter à la file d'attente").
    mutating func append(_ tracks: [Track]) {
        let newItems = tracks.map { QueueItem($0) }
        guard !newItems.isEmpty else { return }
        let firstNewIndex = items.count
        items.append(contentsOf: newItems)
        originalOrder.append(contentsOf: newItems)
        if currentIndex == nil { currentIndex = firstNewIndex }
    }

    /// Removes items. The current item is never removed.
    /// Returns what was removed, for `restore`.
    @discardableResult
    mutating func remove(_ ids: Set<UUID>) -> QueueRemoval? {
        let currentID = currentItem?.id
        var removable = ids
        if let currentID { removable.remove(currentID) }
        let entries = items.enumerated().filter { removable.contains($0.element.id) }.map { index, item in
            QueueRemoval.Entry(item: item, index: index,
                               originalIndex: originalOrder.firstIndex { $0.id == item.id } ?? originalOrder.count)
        }
        items.removeAll { removable.contains($0.id) }
        originalOrder.removeAll { removable.contains($0.id) }
        currentIndex = currentID.flatMap { id in items.firstIndex { $0.id == id } }
            ?? (items.isEmpty ? nil : 0)
        return entries.isEmpty ? nil : QueueRemoval(entries: entries)
    }

    /// Puts removed items back where they were, or as close as possible after the current item.
    mutating func restore(_ removal: QueueRemoval) {
        let base = (currentIndex ?? -1) + 1
        // Ascending order: each index is right once the previous items are back.
        for entry in removal.entries {
            items.insert(entry.item, at: max(base, min(entry.index, items.count)))
        }
        if isShuffled {
            for entry in removal.entries.sorted(by: { $0.originalIndex < $1.originalIndex }) {
                originalOrder.insert(entry.item, at: min(entry.originalIndex, originalOrder.count))
            }
        } else {
            originalOrder = items
        }
        if currentIndex == nil, !items.isEmpty { currentIndex = 0 }
    }

    /// Reorders the "Up next" list. Offsets are relative to `upcoming`.
    mutating func moveUpcoming(fromOffsets source: IndexSet, toOffset destination: Int) {
        let base = (currentIndex ?? -1) + 1
        var upcoming = Array(items[base...])
        upcoming.moveElements(fromOffsets: source, toOffset: destination)
        items.replaceSubrange(base..., with: upcoming)
        if !isShuffled { originalOrder = items }
    }

    mutating func clear() {
        self = PlaybackQueue(repeatMode: repeatMode)
    }

    /// Keeps the played items and the current one, replaces everything after it (radio).
    /// Shuffle is turned off: a radio has a meaningful order.
    mutating func replaceUpcoming(with tracks: [Track]) {
        guard let currentIndex else {
            replace(with: tracks)
            return
        }
        items.replaceSubrange((currentIndex + 1)..., with: tracks.map { QueueItem($0) })
        isShuffled = false
        originalOrder = items
    }

    private init(repeatMode: RepeatMode) {
        self.repeatMode = repeatMode
    }

    init() {}

    // MARK: - Navigation

    @discardableResult
    mutating func jump(to id: UUID) -> Track? {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return nil }
        currentIndex = index
        return items[index].track
    }

    /// Index played after the current one.
    /// - Parameter automatic: `true` when the current track ended by itself
    ///   ("repeat one" only applies then; the Next button always moves on).
    func nextIndex(automatic: Bool) -> Int? {
        guard let currentIndex, !items.isEmpty else { return nil }
        if automatic && repeatMode == .one { return currentIndex }
        if currentIndex + 1 < items.count { return currentIndex + 1 }
        return repeatMode == .off ? nil : 0
    }

    /// Moves to the next item. Returns `nil` at the end of the queue (nothing changes).
    @discardableResult
    mutating func advance(automatic: Bool) -> Track? {
        guard let next = nextIndex(automatic: automatic) else { return nil }
        currentIndex = next
        return items[next].track
    }

    /// Moves to the previous item. At the start, wraps with repeat on, otherwise stays.
    @discardableResult
    mutating func goBack() -> Track? {
        guard let currentIndex else { return nil }
        if currentIndex > 0 {
            self.currentIndex = currentIndex - 1
        } else if repeatMode != .off {
            self.currentIndex = items.count - 1
        }
        return current
    }

    // MARK: - Shuffle

    mutating func setShuffled(_ shuffled: Bool) {
        var generator = SystemRandomNumberGenerator()
        setShuffled(shuffled, using: &generator)
    }

    mutating func setShuffled(_ shuffled: Bool, using generator: inout some RandomNumberGenerator) {
        guard shuffled != isShuffled else { return }
        if shuffled { shuffle(using: &generator) } else { unshuffle() }
    }

    /// The current track stays first; everything else is shuffled after it.
    private mutating func shuffle(using generator: inout some RandomNumberGenerator) {
        isShuffled = true
        guard let current = currentItem else {
            items.shuffle(using: &generator)
            return
        }
        var rest = items.filter { $0.id != current.id }
        rest.shuffle(using: &generator)
        items = [current] + rest
        currentIndex = 0
    }

    private mutating func unshuffle() {
        isShuffled = false
        let currentID = currentItem?.id
        items = originalOrder
        currentIndex = currentID.flatMap { id in items.firstIndex { $0.id == id } }
            ?? (items.isEmpty ? nil : 0)
    }
}
