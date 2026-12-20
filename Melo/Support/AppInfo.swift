import Foundation

/// Static information about the app.
enum AppInfo {
    /// Legal notice shown on first launch and in the About screen.
    static let disclaimer: LocalizedStringResource = "Melo n'est pas affilié à YouTube, YouTube Music ni Google. Les contenus appartiennent à leurs ayants droit respectifs."

    static var version: String {
 let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
 let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    static let youTubeKitURL = URL(string: "https://github.com/alexeichhorn/YouTubeKit")!
}
