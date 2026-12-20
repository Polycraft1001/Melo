import SwiftUI

/// "Up next": reorder, swipe to remove, tap to jump.
struct QueueView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(\.dismiss) private var dismiss

    var body: some View {
 NavigationStack {
     List {
  if let track = player.track {
      Section("En lecture") {
   TrackRow(track: track)
      }
  }
  Section {
      if player.upcoming.isEmpty {
   Text("Rien d'autre dans la file. Ajoute des titres avec « Lire ensuite » ou « Ajouter à la file ».")
.font(.subheadline)
.foregroundStyle(.secondary)
      }
      ForEach(player.upcoming) { item in
   Button { player.jump(to: item) } label: {
TrackRow(track: item.track)
   }
   .buttonStyle(.plain)
      }
      .onMove { player.moveInQueue(from: $0, to: $1) }
      .onDelete { player.removeFromQueue(at: $0) }
  } header: {
      HStack {
   Text("À suivre")
   Spacer()
   if player.isShuffled {
Label("Aléatoire", systemImage: "shuffle").labelStyle(.iconOnly)
    .accessibilityLabel(Text("Lecture aléatoire activée"))
   }
      }
  }
     }
     .listStyle(.insetGrouped)
     .environment(\.editMode, .constant(.active)) // reorder handles always visible
     .navigationTitle("File d'attente")
     .navigationBarTitleDisplayMode(.inline)
     .toolbar {
  ToolbarItem(placement: .confirmationAction) {
      Button("OK") { dismiss() }
  }
     }
 }
 .presentationDetents([.medium, .large])
 .presentationDragIndicator(.visible)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    QueueView()
 .environment(environment.appearance)
        .environment(environment.playerViewModel)
        .onAppear { environment.playerViewModel.play(PreviewData.tracks) }
}
