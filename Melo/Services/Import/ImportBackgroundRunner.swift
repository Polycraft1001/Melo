import UIKit
import UserNotifications

/// Keeps an import running for a while when the app goes to the background,
/// and tells the user when it is done.
///
/// iOS gives a background task about 30 s (sometimes a few minutes): long imports pause
/// after that and resume when the app comes back. Audio playback is not needed for this.
@MainActor
final class ImportBackgroundRunner {
    private var taskID: UIBackgroundTaskIdentifier = .invalid

    func begin() {
        guard taskID == .invalid else { return }
 // Asked here (first import) rather than at launch: the reason is obvious to the user.
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        taskID = UIApplication.shared.beginBackgroundTask(withName: "playlist-import") { [weak self] in
     MainActor.assumeIsolated { self?.end() }
        }
    }

    func end() {
 guard taskID != .invalid else { return }
 UIApplication.shared.endBackgroundTask(taskID)
 taskID = .invalid
    }

    /// Notifies only when the user is not looking at the app.
    func finished(name: String, found: Int, total: Int) {
        defer { end() }
        guard UIApplication.shared.applicationState != .active else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Import terminé")
        content.body = Self.summary(name: name, found: found, total: total)
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "import-\(UUID())", content: content, trigger: nil))
    }

    nonisolated static func summary(name: String, found: Int, total: Int) -> String {
        String(localized: "« \(name) » : \(found) titres trouvés sur \(total). Ouvre Melo pour vérifier et enregistrer.")
    }
}
