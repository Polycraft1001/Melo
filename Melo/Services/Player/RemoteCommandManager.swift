import MediaPlayer

/// Handles lock screen / Control Center / headphone buttons.
@MainActor
final class RemoteCommandManager {
    struct Handlers {
        var play: () -> Void
        var pause: () -> Void
        var togglePlayPause: () -> Void
        var next: () -> Void
        var previous: () -> Void
        var seek: (TimeInterval) -> Void
        var toggleLike: () -> Void
    }

    private let center = MPRemoteCommandCenter.shared()
    private var targets: [(MPRemoteCommand, Any)] = []

    func register(_ handlers: Handlers) {
        unregister()
        add(center.playCommand) { handlers.play() }
        add(center.pauseCommand) { handlers.pause() }
        add(center.togglePlayPauseCommand) { handlers.togglePlayPause() }
        add(center.nextTrackCommand) { handlers.next() }
        add(center.previousTrackCommand) { handlers.previous() }
        add(center.likeCommand) { handlers.toggleLike() }
        center.likeCommand.localizedTitle = String(localized: "J'aime")

        let seek = center.changePlaybackPositionCommand.addTarget { event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            let position = event.positionTime
            MainActor.assumeIsolated { handlers.seek(position) }
            return .success
        }
        targets.append((center.changePlaybackPositionCommand, seek))

        // Skip ±15 s would replace next/previous on the lock screen: keep them off for music.
        center.skipForwardCommand.isEnabled = false
        center.skipBackwardCommand.isEnabled = false
    }

    func setNavigationEnabled(next: Bool, previous: Bool) {
        center.nextTrackCommand.isEnabled = next
        center.previousTrackCommand.isEnabled = previous
    }

    /// `nil` when nothing is playing.
    func setLiked(_ liked: Bool?) {
        center.likeCommand.isEnabled = liked != nil
        center.likeCommand.isActive = liked ?? false
    }

    func unregister() {
        for (command, target) in targets { command.removeTarget(target) }
        targets.removeAll()
    }

    /// MediaPlayer calls handlers on the main thread.
    private func add(_ command: MPRemoteCommand, _ action: @escaping @MainActor () -> Void) {
        command.isEnabled = true
        let target = command.addTarget { _ in
            MainActor.assumeIsolated { action() }
            return .success
        }
        targets.append((command, target))
    }
}
