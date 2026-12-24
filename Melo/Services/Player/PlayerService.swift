import AVFoundation
import Observation

/// Single source of truth for playback.
///
/// Owns the `AVPlayer`, the `PlaybackQueue`, and wires the audio session,
/// Now Playing info and remote commands. Views never talk to AVFoundation directly:
/// they go through `PlayerViewModel`, which reads this object's state.
@MainActor
@Observable
final class PlayerService {
    enum Status: Equatable {
        case idle
        case loading
        case playing
        case paused
        case failed(String)
    }

    // MARK: - Observable state

    private(set) var queue = PlaybackQueue()
    private(set) var status: Status = .idle
    /// Updated twice a second while playing (enough for the progress bar, cheap for the UI).
    private(set) var currentTime: TimeInterval = 0
    private(set) var duration: TimeInterval?
    private(set) var isBuffering = false
    /// Last removal from the queue, while it can still be undone.
    private(set) var lastRemoval: QueueRemoval?

    var currentTrack: Track? { queue.current }
    var isPlaying: Bool { status == .playing }
    /// The current item is a live station: no seeking, no speed, no end.
    var isLive: Bool { currentTrack?.isLive == true }

    /// Called once per started track (after a few seconds of listening), for the history.
    @ObservationIgnored var onTrackStarted: ((Track) -> Void)?
    /// Called once per track listened to for half of its length or 4 minutes, with its start date.
    @ObservationIgnored var onTrackListened: ((Track, Date) -> Void)?
    /// Like button of the lock screen, wired to the library by `AppEnvironment`.
    @ObservationIgnored var onToggleLike: ((Track) -> Void)?
    @ObservationIgnored var isLiked: ((Track) -> Bool)?

    // MARK: - Dependencies

    @ObservationIgnored private let source: any MusicSourceService
    /// Replaced by a new one when two tracks overlap (see `startOverlap`).
    @ObservationIgnored private var player = AVPlayer()
    /// End of the previous track, fading out over the current one.
    @ObservationIgnored private var outgoing: AVPlayer?
    @ObservationIgnored private var outgoingTask: Task<Void, Never>?
    @ObservationIgnored private let audioSession: AudioSessionManager
    @ObservationIgnored private let nowPlaying: NowPlayingManager
    @ObservationIgnored private let remoteCommands = RemoteCommandManager()
    @ObservationIgnored private let liveActivity = LiveActivityController()
    /// Set by `AppEnvironment` in the real app: queue and position kept between launches.
    @ObservationIgnored var sessionStore: PlaybackSessionStore?
    @ObservationIgnored private var lastSavedPosition: TimeInterval = 0

    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var prefetchTask: Task<Void, Never>?
    /// Replaces the stream being played by a file that accepts the equalizer and the booster.
    @ObservationIgnored private var effectTask: Task<Void, Never>?
    /// The audio in `player` goes through the equalizer and the booster (never the case with HLS).
    @ObservationIgnored private var currentItemTakesEffects = false
    /// Gives stall protection back to AVPlayer a few seconds after a start.
    @ObservationIgnored private var stallProtectionTask: Task<Void, Never>?
    /// Gives up on a station that accepts the connection but never sends any sound.
    @ObservationIgnored private var liveTimeoutTask: Task<Void, Never>?
    @ObservationIgnored private var timeObserver: Any?
    @ObservationIgnored private var itemObservations: [NSKeyValueObservation] = []
    /// With HLS and `automaticallyWaitsToMinimizeStalling == false`, a `play()` sent before
    /// the item is ready is dropped by AVPlayer: it is sent again on `.readyToPlay`.
    @ObservationIgnored private var playWhenReady = false
    /// What the user last asked for. Tells a load that will start playing from a silent one.
    @ObservationIgnored private var wantsPlayback = false
    /// Queue item whose audio is in `player`. Nil while another track is being resolved:
    /// the player then still holds the previous one, which must not be resumed.
    @ObservationIgnored private var loadedItemID: UUID?
    @ObservationIgnored private var playerObservations: [NSKeyValueObservation] = []
    @ObservationIgnored private var endObserver: (any NSObjectProtocol)?
    /// Track id for which the stream URL was already refreshed once after an error.
    @ObservationIgnored private var refreshedTrackID: String?
    @ObservationIgnored private var resumeAfterInterruption = false
    /// Next track's asset, opened ~20 s before the end of the current one.
    @ObservationIgnored private var preparedNext: (trackID: String, url: URL, asset: AVURLAsset)?
    @ObservationIgnored private var preloadTask: Task<Void, Never>?
    @ObservationIgnored private var radioTask: Task<Void, Never>?
    @ObservationIgnored let settings: PlaybackSettings
    /// Set by `AppEnvironment` when offline downloads are available.
    @ObservationIgnored weak var offline: OfflineStore?
    /// Normalisation gain of the current stream (1 when unknown or disabled).
    @ObservationIgnored private var trackGain: Float = 1
    /// Real listening of the current item, without the parts skipped by a seek.
    @ObservationIgnored private var listening = ListeningProgress()
    /// Seconds before the end of a track at which the next one is prepared.
    static let preloadLead: TimeInterval = 20
    /// The position is saved each time playback moved by this many seconds.
    static let positionSaveInterval: TimeInterval = 5
    /// A station that is still silent after this many seconds is considered down.
    static let liveTimeout: TimeInterval = 15
    /// Longest wait for the file with effects. After that, the stream starts without them.
    static let effectWait: Duration = .seconds(4)

    private var isCurrentItemLoaded: Bool {
        loadedItemID != nil && loadedItemID == queue.currentItem?.id && player.currentItem != nil
    }

    // MARK: - Sleep timer

    /// Set by the user from the full player. Observable so the menu shows the remaining time.
    private(set) var sleepTimer: SleepTimer?
    @ObservationIgnored private var sleepTask: Task<Void, Never>?

    func setSleepTimer(_ choice: SleepTimer.Choice?) {
        sleepTask?.cancel()
        guard let choice else {
            sleepTimer = nil
            applyVolume(at: currentTime)   // cancelled during the final fade
            return
        }
        let timer = SleepTimer(choice: choice, start: .now)
        sleepTimer = timer
        guard let deadline = timer.deadline else { return }   // end of track: handled in trackDidFinish
        sleepTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow)))
            guard !Task.isCancelled, let self else { return }
            self.pause()
            self.sleepTimer = nil
            // Paused: give the volume back for the next time.
            self.applyVolume(at: self.currentTime)
        }
    }
    @ObservationIgnored private var historyRecordedFor: UUID?

    /// "Previous" restarts the track instead when more than this has been played.
    static let restartThreshold: TimeInterval = 3
    /// A track counts as "listened" (history) after this many seconds.
    static let historyThreshold: TimeInterval = 10

    init(source: any MusicSourceService, settings: PlaybackSettings = PlaybackSettings(defaults: UserDefaults(suiteName: "melo.default")!),
         imageLoader: ImageLoader = .shared) {
        self.source = source
        self.settings = settings
        self.audioSession = AudioSessionManager()
        self.nowPlaying = NowPlayingManager(imageLoader: imageLoader)
        configurePlayer()
        configureCommands()
        settings.onSpeedChange = { [weak self] in self?.applySpeed() }
        EqualizerSettings.shared.onEffectChange = { [weak self] in self?.effectsChanged() }
    }

    // MARK: - Session

    /// Shows the last queue, paused where it was. Nothing is loaded until the user presses play.
    func restoreSession() {
        guard queue.isEmpty, let saved = sessionStore?.load(), let track = saved.queue.current else { return }
        queue = saved.queue
        currentTime = track.isLive ? 0 : saved.position
        lastSavedPosition = currentTime
        duration = track.duration
        // `resume()` sees that no item is loaded and starts a load at `currentTime`.
        status = .paused
        nowPlaying.setTrack(track, duration: track.duration)
        nowPlaying.updatePlayback(elapsed: currentTime, duration: duration, isPlaying: false)
        updateRemoteCommands()
        prefetch([track])
    }

    private func saveQueue() {
        guard !queue.isEmpty else { return }
        sessionStore?.save(queue)
    }

    private func savePosition() {
        guard let item = queue.currentItem else { return }
        lastSavedPosition = currentTime
        sessionStore?.savePosition(currentTime, of: item.id)
    }

    // MARK: - Queue commands

    /// Replaces the queue and plays `tracks[index]`.
    func play(_ tracks: [Track], startAt index: Int = 0, shuffled: Bool = false) {
        guard !tracks.isEmpty else { return }
        lastRemoval = nil
        queue.replace(with: tracks, startAt: index, shuffled: shuffled)
        loadCurrent(autoplay: true)
    }

    func play(_ track: Track) {
        play([track])
    }

    /// Plays `track` at once, then replaces what follows with its radio.
    /// The seed starts immediately; if the radio cannot be loaded the track just plays alone.
    func startRadio(from track: Track) {
        if currentTrack?.id != track.id { play([track]) }
        let seedItem = queue.currentItem?.id
        radioTask?.cancel()
        radioTask = Task { [weak self, source] in
            guard let tracks = try? await source.radio(for: track.id), !Task.isCancelled,
                  let self, self.queue.currentItem?.id == seedItem else { return }
            self.lastRemoval = nil
            self.queue.replaceUpcoming(with: tracks.filter { $0.id != track.id })
            self.didChangeQueue()
        }
    }

    /// Waits for the radio requested by `startRadio` (tests).
    func waitForRadio() async { await radioTask?.value }

    func playNext(_ tracks: [Track]) {
        let wasEmpty = queue.isEmpty
        queue.playNext(tracks)
        if wasEmpty { loadCurrent(autoplay: true) } else { didChangeQueue() }
    }

    func addToQueue(_ tracks: [Track]) {
        let wasEmpty = queue.isEmpty
        queue.append(tracks)
        if wasEmpty { loadCurrent(autoplay: true) } else { didChangeQueue() }
    }

    func removeFromQueue(_ ids: Set<UUID>) {
        lastRemoval = queue.remove(ids)
        didChangeQueue()
    }

    /// Puts the last removed tracks back.
    func undoRemoval() {
        guard let removal = lastRemoval else { return }
        lastRemoval = nil
        queue.restore(removal)
        didChangeQueue()
    }

    func forgetRemoval() { lastRemoval = nil }

    func moveUpcoming(fromOffsets source: IndexSet, toOffset destination: Int) {
        queue.moveUpcoming(fromOffsets: source, toOffset: destination)
        didChangeQueue()
    }

    func jump(to id: UUID) {
        guard queue.jump(to: id) != nil else { return }
        loadCurrent(autoplay: true)
    }

    // MARK: - Transport commands

    func togglePlayPause() {
        if isPlaying || (status == .loading && wantsPlayback) { pause() } else { resume() }
    }

    func resume() {
        switch status {
        case .paused:
            // Paused before the track was ready: the player still holds the previous one (or nothing).
            // A station is always opened again, to come back to the live sound.
            guard isCurrentItemLoaded, !isLive else {
                if currentTrack != nil { loadCurrent(autoplay: true, resumeAt: currentTime) }
                return
            }
            wantsPlayback = true
            audioSession.activate()
            if player.currentItem?.status != .readyToPlay {
                // This `play()` may be dropped: it is sent again on `.readyToPlay`.
                playWhenReady = true
                status = .loading
            }
            player.play()
        case .idle, .failed:
            // Nothing loaded yet (or last load failed): (re)load the current track.
            if currentTrack != nil { loadCurrent(autoplay: true) }
        case .loading:
            // A silent load is in progress: restart it so that it plays.
            if !wantsPlayback, currentTrack != nil { loadCurrent(autoplay: true, resumeAt: currentTime) }
        case .playing:
            break
        }
    }

    func pause() {
        stopOutgoing()
        playWhenReady = false
        wantsPlayback = false
        let wasLoading = status == .loading
        if wasLoading {
            loadTask?.cancel()
            status = .paused
        }
        player.pause()
        savePosition()
        if wasLoading { publishNowPlaying() }
    }

    func next() {
        guard queue.advance(automatic: false) != nil else { return }
        loadCurrent(autoplay: true)
    }

    func previous() {
        if isLive {
            // Nothing to restart: only goes back when there is something before.
            guard queue.currentIndex != 0 else { return }
        } else if currentTime > Self.restartThreshold || queue.currentIndex == 0 && queue.repeatMode == .off {
            seek(to: 0)
            return
        }
        queue.goBack()
        loadCurrent(autoplay: true)
    }

    func seek(to time: TimeInterval) {
        guard !isLive else { return }
        stopOutgoing()
        let target = max(0, min(time, duration ?? time))
        currentTime = target
        savePosition()
        // The player still holds the previous track: the load will start at `currentTime`.
        guard isCurrentItemLoaded else {
            publishNowPlaying()
            return
        }
        // A small tolerance lets AVPlayer jump to the nearest HLS segment boundary
        // instead of decoding up to the exact frame: seeking feels instant.
        let tolerance = CMTime(seconds: 0.5, preferredTimescale: 600)
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600),
                    toleranceBefore: tolerance, toleranceAfter: tolerance) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isCurrentItemLoaded else { return }
                // HLS without automatic waiting can stop after a seek: resume if we were playing.
                if self.status == .playing || self.status == .loading, self.player.rate == 0 { self.player.play() }
                self.publishNowPlaying()
            }
        }
    }

    func setShuffled(_ shuffled: Bool) {
        queue.setShuffled(shuffled)
        didChangeQueue()
    }

    func cycleRepeatMode() {
        queue.repeatMode = queue.repeatMode.next
        didChangeQueue()
    }

    func stop() {
        stopOutgoing()
        preloadTask?.cancel()
        preloadTask = nil
        preparedNext = nil
        setSleepTimer(nil)
        loadTask?.cancel()
        effectTask?.cancel()
        prefetchTask?.cancel()
        stallProtectionTask?.cancel()
        liveTimeoutTask?.cancel()
        loadedItemID = nil
        playWhenReady = false
        wantsPlayback = false
        player.pause()
        player.replaceCurrentItem(with: nil)
        queue.clear()
        lastRemoval = nil
        sessionStore?.clear()
        status = .idle
        currentTime = 0
        duration = nil
        nowPlaying.clear()
        updateRemoteCommands()
        liveActivity.end()
    }

    // MARK: - Loading

    private func loadCurrent(autoplay: Bool, forceRefresh: Bool = false, resumeAt requested: TimeInterval = 0,
                             keepsOutgoing: Bool = false) {
        if !keepsOutgoing { stopOutgoing() }
        loadTask?.cancel()
        effectTask?.cancel()
        prefetchTask?.cancel()
        stallProtectionTask?.cancel()
        liveTimeoutTask?.cancel()
        guard let item = queue.currentItem else { stop(); return }
        let track = item.track
        let position = track.isLive ? 0 : requested

        if !forceRefresh { refreshedTrackID = nil }
        if historyRecordedFor != item.id { historyRecordedFor = nil }
        if listening.itemID != item.id { listening = ListeningProgress(itemID: item.id) }
        loadedItemID = nil
        playWhenReady = false
        wantsPlayback = autoplay
        player.pause()
        status = .loading
        currentTime = position
        duration = track.duration
        nowPlaying.setTrack(track, duration: track.duration)
        updateRemoteCommands()
        saveQueue()
        savePosition()

        // After an error, the file with effects may be the cause: play the normal stream.
        if forceRefresh { EffectAudio.shared.remove(track.id) }
        let wantsEffects = !forceRefresh && canAddEffects(to: track)
        if wantsEffects { Task { await EffectAudio.shared.keepOnly(track.id) } }

        // Downloaded copy first: no network, no expiry.
        if let offline, let local = offline.localURL(for: track.id) {
            let withEffects = wantsEffects ? EffectAudio.shared.cachedFile(for: track.id) : nil
            start(StreamInfo(trackID: track.id, url: withEffects ?? local, expiresAt: .distantFuture,
                             loudnessDB: offline.loudnessDB(for: track.id)),
                  autoplay: autoplay, at: position)
            if wantsEffects { addEffectsWhenReady() }
            return
        }

        loadTask = Task { [weak self, source] in
            do {
                let stream = try await source.stream(for: track.id, forceRefresh: forceRefresh)
                var playable = stream
                if wantsEffects, let file = try await EffectAudio.shared.file(for: stream, within: Self.effectWait) {
                    playable = file
                }
                guard !Task.isCancelled, let self, self.queue.currentItem?.id == item.id else { return }
                // `currentTime` and not `position`: the user may have seeked during the load.
                self.start(playable, autoplay: autoplay, at: self.currentTime)
                if wantsEffects { self.addEffectsWhenReady() }
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, let self, self.queue.currentItem?.id == item.id else { return }
                self.handleLoadFailure(MusicSourceError.from(error), track: track)
            }
        }
    }

    private func start(_ stream: StreamInfo, autoplay: Bool, at position: TimeInterval) {
        let isLive = isLive
        // Reuse the asset prepared near the end of the previous track (playlist already loaded).
        let asset: AVURLAsset
        if let prepared = preparedNext, prepared.trackID == currentTrack?.id, prepared.url == stream.url {
            asset = prepared.asset
        } else {
            asset = Self.makeAsset(stream.url)
        }
        preparedNext = nil
        preloadTask?.cancel()
        preloadTask = nil
        let item = AVPlayerItem(asset: asset)
        // Only plain files go through an audio tap: HLS does not support it.
        currentItemTakesEffects = !isLive && !EffectAudio.isHLS(stream)
        trackGain = PlaybackSettings.normalizationGain(loudnessDB: stream.loudnessDB)
        applyVolume(at: position)
        // Small buffer while streaming. AVPlayer chooses for a live stream.
        item.preferredForwardBufferDuration = isLive ? 0 : 30
        observe(item)
        if currentItemTakesEffects {
            Task { [weak item] in
                guard let mix = await Equalizer.audioMix(for: asset) else { return }
                item?.audioMix = mix
            }
        }
        // Start as soon as a little audio is buffered instead of waiting for a "safe" buffer.
        player.automaticallyWaitsToMinimizeStalling = isLive
        player.defaultRate = isLive ? 1 : Float(settings.speed)
        player.replaceCurrentItem(with: item)
        loadedItemID = queue.currentItem?.id
        if position > 0 {
            player.seek(to: CMTime(seconds: position, preferredTimescale: 600))
        }
        playWhenReady = autoplay
        if autoplay {
            audioSession.activate()
            player.play()
        } else {
            status = .paused
        }
        // Once started, let AVPlayer protect against stalls again. Cancelled by the next load,
        // otherwise the delay of one track would apply to the following one.
        stallProtectionTask?.cancel()
        stallProtectionTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            self?.player.automaticallyWaitsToMinimizeStalling = true
        }
        if isLive, autoplay { watchLiveStart() }
        prefetchUpcoming()
    }

    private static func makeAsset(_ url: URL) -> AVURLAsset {
        // Precise duration is not needed to start: avoids extra work before the first bytes play.
        // A raw AAC file has no index: without it, its duration and its seeks would be wrong.
        let isRawAAC = url.isFileURL && url.pathExtension == "aac"
        return AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: isRawAAC])
    }

    private func watchLiveStart() {
        liveTimeoutTask?.cancel()
        let itemID = loadedItemID
        liveTimeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.liveTimeout))
            guard !Task.isCancelled, let self, self.isLive, self.loadedItemID == itemID,
                  self.status == .loading else { return }
            self.failStation()
        }
    }

    private func failStation() {
        liveTimeoutTask?.cancel()
        playWhenReady = false
        wantsPlayback = false
        loadedItemID = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
        status = .failed(L("Cette station ne répond pas. Essaie-en une autre."))
        publishNowPlaying()
    }

    /// Resolves the next tracks' URLs in advance so they start instantly.
    private func prefetchUpcoming() {
        prefetchTask?.cancel()
        let ids = upcomingIDs(limit: 2)
        guard !ids.isEmpty else { return }
        prefetchTask = Task { [source] in
            try? await Task.sleep(for: .milliseconds(300)) // let the current track grab the bandwidth first
            guard !Task.isCancelled else { return }
            await source.prefetch(ids)
        }
    }

    /// Volume = normalisation gain × fade factor × end of the sleep timer. Updated by the 0.5 s
    /// time observer, which is smooth enough for fades of several seconds.
    private func applyVolume(at time: TimeInterval) {
        // The booster replaces the normalisation, which would cancel its effect.
        let isBoosted = currentItemTakesEffects && EqualizerSettings.shared.setup.booster.isActive
        let gain = settings.normalizeVolume && !isBoosted ? trackGain : 1
        let fade = isLive ? 1 : PlaybackSettings.fadeFactor(time: time, duration: duration, fade: settings.fadeDuration)
        let volume = gain * fade * (sleepTimer?.fadeFactor() ?? 1)
        if abs(player.volume - volume) > 0.005 { player.volume = volume }
    }

    /// `play()` uses `defaultRate`; a player already running needs its rate changed too.
    private func applySpeed() {
        guard !isLive else { return }
        let speed = Float(settings.speed)
        player.defaultRate = speed
        if player.rate != 0 { player.rate = speed }
        publishNowPlaying()
    }

    // MARK: - Equalizer and booster

    /// Imported files always accept the effects: nothing to prepare.
    private func canAddEffects(to track: Track) -> Bool {
        EqualizerSettings.shared.setup.hasEffect && !track.isLive && !track.isLocal
    }

    /// The equalizer or the booster was switched on or off.
    private func effectsChanged() {
        applyVolume(at: currentTime)
        // The next track may have been prepared as HLS.
        preloadTask?.cancel()
        preloadTask = nil
        preparedNext = nil
        addEffectsWhenReady()
    }

    /// Prepares a file that accepts the effects while the stream plays, then goes on with it
    /// from the same position. Without a connection, the track simply stays without effects.
    private func addEffectsWhenReady() {
        effectTask?.cancel()
        guard isCurrentItemLoaded, !currentItemTakesEffects, let item = queue.currentItem, canAddEffects(to: item.track),
              // A downloaded track needs the network here: respect "Wi-Fi only".
              offline?.localURL(for: item.track.id) == nil || offline?.canDownload == true else { return }
        effectTask = Task { [weak self, source] in
            guard let stream = try? await source.stream(for: item.track.id, forceRefresh: false),
                  let file = try? await EffectAudio.shared.file(for: stream),
                  !Task.isCancelled, let self, self.loadedItemID == item.id, self.isCurrentItemLoaded,
                  self.canAddEffects(to: item.track) else { return }
            let position = self.player.currentTime().seconds
            // Too close to the end, the change would be heard for nothing.
            if let duration = self.duration, duration - position < 5 { return }
            self.start(file, autoplay: self.status == .playing || (self.status == .loading && self.wantsPlayback),
                       at: position.isFinite ? position : self.currentTime)
        }
    }

    // MARK: - Overlap of two tracks

    /// Starts the next track over the end of this one. Only when the next one can start at once;
    /// otherwise the usual fade-out, then fade-in, is used. Returns `true` if the track changed.
    private func overlapIfNeeded(at seconds: TimeInterval) -> Bool {
        guard settings.overlapsTracks, status == .playing, outgoing == nil, let duration,
              PlaybackSettings.isInOverlap(time: seconds, duration: duration, fade: settings.fadeDuration),
              sleepTimer?.choice != .endOfTrack,
              let next = queue.nextTrack, next.id != currentTrack?.id,
              preparedNext?.trackID == next.id || offline?.localURL(for: next.id) != nil else { return false }
        startOverlap(remaining: (duration - seconds) / max(settings.speed, 0.1))
        return true
    }

    private func startOverlap(remaining: TimeInterval) {
        let ending = player
        let volume = ending.volume
        detachObservers()
        player = AVPlayer()
        configurePlayer()
        outgoing = ending
        outgoingTask = Task { [weak self] in
            let steps = max(Int(remaining / 0.1), 1)
            for step in 1...steps {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled else { return }
                ending.volume = volume * (1 - Float(step) / Float(steps))
            }
            self?.stopOutgoing()
        }
        queue.advance(automatic: true)
        loadCurrent(autoplay: true, keepsOutgoing: true)
    }

    private func stopOutgoing() {
        outgoingTask?.cancel()
        outgoingTask = nil
        outgoing?.pause()
        outgoing?.replaceCurrentItem(with: nil)
        outgoing = nil
    }

    /// Opens the next track's audio ahead of time so the change of track has no gap.
    /// Without effects, only the HLS playlist is opened (no audio is downloaded twice). It is used
    /// by `start` if the next track and its URL are still the same.
    private func preloadNext() {
        guard preloadTask == nil, preparedNext == nil,
              let next = queue.nextTrack, next.id != currentTrack?.id else { return }
        let wantsEffects = canAddEffects(to: next)
        preloadTask = Task { [weak self, source] in
            guard let stream = try? await source.stream(for: next.id, forceRefresh: false), !Task.isCancelled else { return }
            var url = stream.url
            if wantsEffects, let file = try? await EffectAudio.shared.file(for: stream) { url = file.url }
            let asset = Self.makeAsset(url)
            _ = try? await asset.load(.isPlayable)
            guard !Task.isCancelled, let self else { return }
            self.preparedNext = (next.id, url, asset)
        }
    }

    private func upcomingIDs(limit: Int) -> [String] {
        var ids: [String] = []
        if let next = queue.nextTrack, next.id != currentTrack?.id { ids.append(next.id) }
        for item in queue.upcoming where ids.count < limit && !ids.contains(item.track.id) {
            ids.append(item.track.id)
        }
        return ids
    }

    /// Called when a list of tracks appears: resolve the first ones before the user taps.
    func prefetch(_ tracks: [Track]) {
        let ids = tracks.prefix(3).map(\.id)
        guard !ids.isEmpty else { return }
        Task { [source] in await source.prefetch(ids) }
    }

    /// Warms the stream extractor right after launch.
    func warmUp() {
        Task(priority: .utility) { [source] in await source.warmUp() }
    }

    private func handleLoadFailure(_ error: MusicSourceError, track: Track) {
        // Without a connection, the station is not to blame: keep the usual message.
        if track.isLive, error != .noConnection {
            failStation()
            return
        }
        status = .failed(error.errorDescription ?? "")
        // A track that cannot be played (blocked, private…) should not stop the whole queue.
        if case .streamUnavailable = error, queue.hasNext {
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(2))
                guard let self, self.currentTrack?.id == track.id, case .failed = self.status else { return }
                self.next()
            }
        }
    }

    /// The player failed while playing: stream URLs expire, so refresh once and resume.
    private func handlePlaybackError(_ error: (any Error)?) {
        guard let track = currentTrack else { return }
        if refreshedTrackID != track.id {
            refreshedTrackID = track.id
            loadCurrent(autoplay: true, forceRefresh: true, resumeAt: currentTime)
        } else {
            handleLoadFailure(.streamUnavailable(.unavailable), track: track)
        }
    }

    private func trackDidFinish() {
        if isLive {
            // A station never ends: the connection was cut.
            handlePlaybackError(nil)
            return
        }
        // The same item plays again with "repeat one": it is a new listening.
        listening = ListeningProgress(itemID: queue.currentItem?.id)
        if sleepTimer?.choice == .endOfTrack {
            sleepTimer = nil
            player.pause()
            // Move on so that "play" resumes with the next track, not the end of this one.
            if queue.advance(automatic: true) != nil { loadCurrent(autoplay: false) }
            return
        }
        if queue.advance(automatic: true) != nil {
            loadCurrent(autoplay: true)
        } else {
            // End of the queue: go back to the start, paused.
            player.pause()
            seek(to: 0)
            status = .paused
            publishNowPlaying()
        }
    }

    private func didChangeQueue() {
        // The next track may have changed: drop the prepared one.
        preloadTask?.cancel()
        preloadTask = nil
        preparedNext = nil
        updateRemoteCommands()
        prefetchUpcoming()
        saveQueue()
    }

    // MARK: - Observation

    /// Settings and observers of `player`, for the first one and for each one created by an overlap.
    private func configurePlayer() {
        player.automaticallyWaitsToMinimizeStalling = true
        player.actionAtItemEnd = .pause
        player.defaultRate = Float(settings.speed)
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
                                                      queue: .main) { [weak self] time in
            MainActor.assumeIsolated { self?.tick(time.seconds) }
        }

        playerObservations = [
            player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
                let status = player.timeControlStatus
                let playerID = ObjectIdentifier(player)
                Task { @MainActor in
                    // A late message from the player that is fading out must be ignored.
                    guard let self, ObjectIdentifier(self.player) == playerID else { return }
                    self.timeControlStatusChanged(status)
                }
            },
        ]
    }

    private func detachObservers() {
        // An observer can only be removed from the player that created it.
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        timeObserver = nil
        playerObservations = []
        itemObservations = []
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = nil
    }

    private func configureCommands() {
        audioSession.onEvent = { [weak self] event in self?.handle(event) }
        remoteCommands.register(.init(
            play: { [weak self] in self?.resume() },
            pause: { [weak self] in self?.pause() },
            togglePlayPause: { [weak self] in self?.togglePlayPause() },
            next: { [weak self] in self?.next() },
            previous: { [weak self] in self?.previous() },
            seek: { [weak self] in self?.seek(to: $0) },
            toggleLike: { [weak self] in self?.toggleLike() }
        ))
        updateRemoteCommands()
    }

    private func observe(_ item: AVPlayerItem) {
        itemObservations = [
            item.observe(\.status, options: [.new]) { [weak self] item, _ in
                let status = item.status
                let error = item.error
                let itemID = ObjectIdentifier(item)
                Task { @MainActor in
                    guard let self, self.player.currentItem.map(ObjectIdentifier.init) == itemID else { return }
                    if status == .failed { self.handlePlaybackError(error) }
                    if status == .readyToPlay, self.playWhenReady {
                        self.playWhenReady = false
                        if self.player.rate == 0 { self.player.play() }
                    }
                }
            },
            item.observe(\.duration, options: [.new]) { [weak self] item, _ in
                let seconds = item.duration.seconds
                let itemID = ObjectIdentifier(item)
                Task { @MainActor in
                    guard let self, self.player.currentItem.map(ObjectIdentifier.init) == itemID,
                          !self.isLive, seconds.isFinite, seconds > 0 else { return }
                    self.duration = seconds
                    self.publishNowPlaying()
                }
            },
        ]

        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification,
                                                             object: item, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.trackDidFinish() }
        }
    }

    private func tick(_ seconds: TimeInterval) {
        // While another track loads, these ticks still come from the previous one.
        guard isCurrentItemLoaded, seconds.isFinite, status == .playing || status == .paused else { return }
        currentTime = seconds
        listening.advance(to: seconds)
        if isLive {
            // Played well for a while: a later cut gets a new attempt.
            if listening.seconds > 30 { refreshedTrackID = nil }
            applyVolume(at: seconds)
            return
        }
        if let item = queue.currentItem {
            if seconds >= Self.historyThreshold, historyRecordedFor != item.id {
                historyRecordedFor = item.id
                onTrackStarted?(item.track)
            }
            if let startedAt = listening.takeCompletion(duration: duration) { onTrackListened?(item.track, startedAt) }
        }
        if overlapIfNeeded(at: seconds) { return }
        applyVolume(at: seconds)
        if abs(seconds - lastSavedPosition) >= Self.positionSaveInterval { savePosition() }
        if let duration, duration - seconds <= Self.preloadLead, status == .playing { preloadNext() }
    }

    private func timeControlStatusChanged(_ timeControl: AVPlayer.TimeControlStatus) {
        guard player.currentItem != nil else { return }
        isBuffering = timeControl == .waitingToPlayAtSpecifiedRate
        switch timeControl {
        case .playing:
            status = .playing
        case .paused:
            // Keep "loading" (new item being prepared) and "failed" (error message shown).
            if status == .playing { status = .paused }
        case .waitingToPlayAtSpecifiedRate:
            if status != .playing { status = .loading }
        @unknown default: break
        }
        publishNowPlaying()
    }

    private func handle(_ event: AudioSessionManager.Event) {
        switch event {
        case .interruptionBegan:
            stopOutgoing()
            resumeAfterInterruption = isPlaying
            status = .paused
        case .interruptionEnded(let shouldResume):
            if shouldResume && resumeAfterInterruption { resume() }
            resumeAfterInterruption = false
        case .outputLost:
            pause()
        case .mediaServicesReset:
            if currentTrack != nil { loadCurrent(autoplay: false, resumeAt: currentTime) }
        }
    }

    private func publishNowPlaying() {
        nowPlaying.updatePlayback(elapsed: currentTime, duration: duration, isPlaying: isPlaying,
                                  speed: isLive ? 1 : settings.speed)
        liveActivity.update(track: currentTrack, isPlaying: isPlaying, elapsed: currentTime, duration: duration)
    }

    /// Fills the "recently played" widget from the history the first time.
    func seedWidgets(with tracks: [Track]) {
        liveActivity.seedRecents(with: tracks)
    }

    private func toggleLike() {
        guard let track = currentTrack else { return }
        onToggleLike?(track)
        refreshLikeState()
    }

    /// Shows on the lock screen whether the current track is liked.
    func refreshLikeState() {
        remoteCommands.setLiked(currentTrack.map { isLiked?($0) ?? false })
    }

    private func updateRemoteCommands() {
        remoteCommands.setNavigationEnabled(next: queue.hasNext, previous: currentTrack != nil)
        refreshLikeState()
    }
}
