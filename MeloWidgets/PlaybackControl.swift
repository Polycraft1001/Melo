import SwiftUI
import WidgetKit

/// Play/pause button for Control Center, the lock screen and the Action button.
@available(iOS 18.0, *)
struct PlaybackControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: PlaybackControlKind.id, provider: Provider()) { isPlaying in
            ControlWidgetButton(action: TogglePlayPauseIntent()) {
                Label(isPlaying ? "Pause" : "Lecture", systemImage: isPlaying ? "pause.fill" : "play.fill")
            }
        }
        .displayName("Lecture / pause")
        .description("Lance ou met en pause la musique dans Melo.")
    }

    struct Provider: ControlValueProvider {
        let previewValue = false

        func currentValue() async throws -> Bool {
            WidgetTrack.load()?.isPlaying ?? false
        }
    }
}
