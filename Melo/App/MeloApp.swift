import SwiftUI

@main
struct MeloApp: App {
    @State private var environment = AppEnvironment.live()

    var body: some Scene {
        WindowGroup {
     RootView()
         .meloEnvironment(environment)
  .task { environment.player.warmUp() }
 }
    }
}
