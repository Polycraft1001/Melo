import SwiftUI

@main
struct MeloApp: App {
    var body: some Scene {
        WindowGroup {
     // Temporary root: replaced by RootView once the services are in place.
            NavigationStack {
         List(PreviewData.tracks) { track in
      VStack(alignment: .leading) {
          Text(track.title).font(.headline)
   Text(track.artistName).font(.subheadline).foregroundStyle(.secondary)
      }
  }
         .navigationTitle("Melo")
     }
 }
    }
}
