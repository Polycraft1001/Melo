import SwiftUI

@main
struct MeloApp: App {
    @State private var environment = AppEnvironment.live()

    var body: some Scene {
        WindowGroup {
            RootView()
                .modifier(LaunchTasks())
                .meloEnvironment(environment)
                .task {
                    ThemeReveal.install()
                    environment.player.warmUp()
                }
        }
    }
}
