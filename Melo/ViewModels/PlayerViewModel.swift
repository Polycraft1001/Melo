import SwiftUI
import Observation

/// Everything the mini player, full player and queue screens need.
/// Thin layer over `PlayerService` + library actions + artwork color.
@MainActor
@Observable
final class PlayerViewModel {
    let service: PlayerService
    @ObservationIgnored private let library: LibraryRepository
    @ObservationIgnored private let appearance: AppearanceSettings
    @ObservationIgnored private let imageLoader: ImageLoader

    var isFullPlayerPresented = false
    var isQueuePresented = false
    /// Position shown while the user drags the progress bar (the player is not seeked until release).
    var scrubbingTime: TimeInterval?

    @ObservationIgnored private var colorTask: Task<Void, Never>?
    @ObservationIgnored private var colorTrackID: String?

    init(service: PlayerService, library: LibraryRepository, appearance: AppearanceSettings,
         imageLoader: ImageLoader = .shared) {
        self.service = service
        self.library = library
        self.appearance = appearance
        self.imageLoader = imageLoader
        service.onTrackStarted = { [weak library] track in library?.recordPlay(track) }
    }

    // MARK: - State

    var track: Track? { service.currentTrack }
    var hasTrack: Bool { track != nil }
    var isPlaying: Bool { service.isPlaying }
    /// After a failure, the player may still report that it is waiting for data.
    var isLoading: Bool { service.status == .loading || (service.isBuffering && errorMessage == nil) }
    var errorMessage: String? {
        if case .failed(let message) = service.status { message } else { nil }
    }

    var duration: TimeInterval { service.duration ?? track?.duration ?? 0 }
    var displayedTime: TimeInterval { scrubbingTime ?? service.currentTime }
    var progress: Double {
        duration > 0 ? min(max(displayedTime / duration, 0), 1) : 0
    }
    var elapsedText: String { DurationFormatter.string(from: displayedTime) }
    var remainingText: String {
        duration > 0 ? "-" + DurationFormatter.string(from: max(duration - displayedTime, 0)) : "--:--"
    }

    var isShuffled: Bool { service.queue.isShuffled }
    var repeatMode: RepeatMode { service.queue.repeatMode }
    var upcoming: [QueueItem] { service.queue.upcoming }
    var canGoNext: Bool { service.queue.hasNext }

    var isFavorite: Bool {
        guard let track else { return false }
        return library.isFavorite(track.id)
    }

    // MARK: - Actions

    func play(_ tracks: [Track], startAt index: Int = 0) {
        service.play(tracks, startAt: index)
    }

    func shufflePlay(_ tracks: [Track]) {
        guard !tracks.isEmpty else { return }
        service.play(tracks, startAt: Int.random(in: tracks.indices), shuffled: true)
    }

    /// Whether `tracks` is the collection currently playing (for play/pause buttons on pages).
    func isPlaying(_ tracks: [Track]) -> Bool {
        guard isPlaying, let id = track?.id else { return false }
        return tracks.contains { $0.id == id }
    }

    /// Play button of a collection page: toggles if it is already playing, otherwise starts it.
    func playOrToggle(_ tracks: [Track]) {
        if let id = track?.id, tracks.contains(where: { $0.id == id }) {
            togglePlayPause()
        } else {
            play(tracks)
        }
    }

    func prefetch(_ tracks: [Track]) { service.prefetch(tracks) }

    func togglePlayPause() { service.togglePlayPause() }
    func next() { service.next() }
    func previous() { service.previous() }
    func toggleShuffle() { service.setShuffled(!isShuffled) }
    func cycleRepeat() { service.cycleRepeatMode() }
    func playNext(_ track: Track) { service.playNext([track]) }
    func startRadio(from track: Track) { service.startRadio(from: track) }
    func addToQueue(_ track: Track) { service.addToQueue([track]) }
    func playNext(_ tracks: [Track]) { service.playNext(tracks) }
    func addToQueue(_ tracks: [Track]) { service.addToQueue(tracks) }
    func jump(to item: QueueItem) { service.jump(to: item.id) }
    func removeFromQueue(at offsets: IndexSet) {
        service.removeFromQueue(Set(offsets.map { upcoming[$0].id }))
    }
    func moveInQueue(from source: IndexSet, to destination: Int) {
        service.moveUpcoming(fromOffsets: source, toOffset: destination)
    }
    func stop() {
        isFullPlayerPresented = false
        service.stop()
    }

    func toggleFavorite() {
        guard let track else { return }
        library.toggleFavorite(track)
    }

    func beginScrubbing(at progress: Double) {
        scrubbingTime = progress * duration
    }

    func endScrubbing() {
        guard let time = scrubbingTime else { return }
        service.seek(to: time)
        scrubbingTime = nil
    }

    func skip(by seconds: TimeInterval) {
        service.seek(to: service.currentTime + seconds)
    }

    func seek(to time: TimeInterval) { service.seek(to: time) }

    // MARK: - Artwork color

    /// Called by the root view when the track changes.
    func updateArtworkColor() {
        guard let track, track.id != colorTrackID else { return }
        colorTrackID = track.id
        colorTask?.cancel()
        guard let url = track.artworkURL else {
            withAnimation(.easeInOut(duration: 0.6)) { appearance.artworkColor = nil }
            return
        }
        colorTask = Task { [imageLoader, appearance] in
            guard let image = try? await imageLoader.image(for: url),
                  let color = await ArtworkPalette.accentColor(for: image),
                  !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.6)) { appearance.artworkColor = Color(uiColor: color) }
        }
    }
}
