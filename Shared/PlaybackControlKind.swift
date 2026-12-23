import WidgetKit

/// Control Center button (iOS 18), declared in the extension and refreshed by the app.
enum PlaybackControlKind {
    static let id = "org.francestudent.melo.playback-control"

    static func reload() {
        if #available(iOS 18.0, *) {
            ControlCenter.shared.reloadControls(ofKind: id)
        }
    }
}
