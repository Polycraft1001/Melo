import AVFoundation

/// Configures `AVAudioSession` for background music and reports system events
/// (phone calls, Siri, other apps, headphones unplugged) to the player.
@MainActor
final class AudioSessionManager {
    enum Event: Sendable {
 /// Another app or a call took the audio: playback was stopped by the system.
        case interruptionBegan
 /// The interruption ended; `shouldResume` is true when iOS suggests resuming.
        case interruptionEnded(shouldResume: Bool)
 /// The current output disappeared (headphones unplugged, Bluetooth disconnected).
 case outputLost
        /// Media services were reset: the player must be rebuilt.
        case mediaServicesReset
    }

    var onEvent: ((Event) -> Void)?

    private let session = AVAudioSession.sharedInstance()
    private var observers: [any NSObjectProtocol] = []

    init() {
        let center = NotificationCenter.default
        observers = [
     center.addObserver(forName: AVAudioSession.interruptionNotification, object: session, queue: .main) { [weak self] note in
         let info = Self.interruption(from: note)
  MainActor.assumeIsolated { self?.handleInterruption(info) }
     },
     center.addObserver(forName: AVAudioSession.routeChangeNotification, object: session, queue: .main) { [weak self] note in
  let reason = Self.routeChangeReason(from: note)
  MainActor.assumeIsolated { self?.handleRouteChange(reason) }
     },
     center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: session, queue: .main) { [weak self] _ in
  MainActor.assumeIsolated {
      self?.configure()
      self?.onEvent?(.mediaServicesReset)
  }
     },
 ]
        configure()
    }

    /// `.playback` keeps playing with the silent switch on, in background and on the lock screen.
    func configure() {
        do {
     try session.setCategory(.playback, mode: .default, policy: .longFormAudio)
 } catch {
     print("[Audio] setCategory failed: \(error)")
        }
    }

    /// Activated lazily on first play, so launching the app does not stop other apps' audio.
    func activate() {
        do {
     try session.setActive(true)
        } catch {
     print("[Audio] setActive failed: \(error)")
 }
    }

    // MARK: - Notifications

    private struct InterruptionInfo: Sendable {
 let began: Bool
        let shouldResume: Bool
    }

    nonisolated private static func interruption(from note: Notification) -> InterruptionInfo? {
        guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
let type = AVAudioSession.InterruptionType(rawValue: raw) else { return nil }
        let options = (note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt)
     .map(AVAudioSession.InterruptionOptions.init(rawValue:)) ?? []
 return InterruptionInfo(began: type == .began, shouldResume: options.contains(.shouldResume))
    }

    nonisolated private static func routeChangeReason(from note: Notification) -> AVAudioSession.RouteChangeReason? {
 (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt).flatMap(AVAudioSession.RouteChangeReason.init(rawValue:))
    }

    private func handleInterruption(_ info: InterruptionInfo?) {
 guard let info else { return }
 onEvent?(info.began ? .interruptionBegan : .interruptionEnded(shouldResume: info.shouldResume))
    }

    private func handleRouteChange(_ reason: AVAudioSession.RouteChangeReason?) {
 // Apple's guideline: pause when the previous output is gone (never auto-resume on reconnect).
        if reason == .oldDeviceUnavailable { onEvent?(.outputLost) }
    }
}
