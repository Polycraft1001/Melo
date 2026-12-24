import AVFoundation
import Observation

/// One game. It has its own player: the main one would show the title on the lock screen.
@MainActor
@Observable
final class BlindTestGame {
    enum Phase: Equatable {
        case loading
        case playing
        /// `nil` when the time ran out.
        case answered(String?)
        case finished
        /// Too many extracts could not be played.
        case failed
    }

    static let extractLength: TimeInterval = 15
    private static let loadingLimit: TimeInterval = 15

    private(set) var phase: Phase = .loading
    private(set) var index = 0
    private(set) var score = 0
    /// Extracts really heard: the ones that could not be played do not count.
    private(set) var playedCount = 0
    private(set) var remaining = BlindTestGame.extractLength
    private(set) var questions: [BlindTestQuestion] = []

    var question: BlindTestQuestion? { questions.indices.contains(index) ? questions[index] : nil }

    @ObservationIgnored private let tracks: [Track]
    @ObservationIgnored private let source: any MusicSourceService
    @ObservationIgnored private weak var offline: OfflineStore?
    @ObservationIgnored private let player = AVPlayer()
    @ObservationIgnored private var task: Task<Void, Never>?

    init(tracks: [Track], source: any MusicSourceService, offline: OfflineStore?) {
        self.tracks = tracks
        self.source = source
        self.offline = offline
    }

    func start() {
        var generator = SystemRandomNumberGenerator()
        questions = BlindTest.questions(from: tracks, using: &generator)
        index = 0
        score = 0
        playedCount = 0
        playQuestion()
    }

    func answer(_ track: Track) {
        guard phase == .playing, let question else { return }
        if track.id == question.answer.id { score += 1 }
        playedCount += 1
        // The extract goes on behind the answer.
        phase = .answered(track.id)
    }

    func next() {
        index += 1
        playQuestion()
    }

    func stop() {
        task?.cancel()
        player.pause()
        player.replaceCurrentItem(with: nil)
    }

    private func playQuestion() {
        stop()
        guard let question else {
            phase = playedCount > 0 ? .finished : .failed
            return
        }
        phase = .loading
        remaining = Self.extractLength
        task = Task { [weak self] in await self?.run(question.answer) }
    }

    private func run(_ track: Track) async {
        do {
            let url: URL
            if let local = offline?.localURL(for: track.id) {
                url = local
            } else {
                url = try await source.stream(for: track.id).url
            }
            guard !Task.isCancelled else { return }
            try? AVAudioSession.sharedInstance().setActive(true)
            player.replaceCurrentItem(with: AVPlayerItem(url: url))
            let start = BlindTest.extractStart(duration: track.duration, length: Self.extractLength)
            if start > 0 { await player.seek(to: CMTime(seconds: start, preferredTimescale: 600)) }
            guard !Task.isCancelled else { return }
            player.play()
        } catch {
            if !Task.isCancelled { next() }
            return
        }
        // The countdown only moves while there is sound.
        var waited: TimeInterval = 0
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(100))
            guard !Task.isCancelled else { return }
            if player.timeControlStatus == .playing {
                if phase == .loading { phase = .playing }
                remaining = max(0, remaining - 0.1)
            } else if phase == .loading {
                waited += 0.1
                if player.currentItem?.status == .failed || waited > Self.loadingLimit {
                    next()
                    return
                }
            }
            if remaining == 0 {
                player.pause()
                if phase == .playing {
                    playedCount += 1
                    phase = .answered(nil)
                }
                return
            }
        }
    }
}
