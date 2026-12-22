import SwiftUI

/// "Up next": reorder, swipe to remove, tap to jump.
struct QueueView: View {
    @Environment(PlayerViewModel.self) private var player
    @Environment(\.dismiss) private var dismiss

    var body: some View {
 NavigationStack {
     List {
  if let track = player.track {
      Section {
   TrackRow(track: track).meloRow()
      } header: {
   SectionHeader(title: "En lecture").padding(.horizontal, -16)
      }
  }
         Section {
      if player.upcoming.isEmpty {
          Text("Rien d'autre dans la file. Ajoute des titres avec « Lire ensuite » ou « Ajouter à la file ».")
       .font(.subheadline)
       .foregroundStyle(Palette.textSecondary)
       .padding(14)
       .frame(maxWidth: .infinity, alignment: .leading)
       .meloPanel()
       .meloRow()
      }
      ForEach(player.upcoming) { item in
   Button { player.jump(to: item) } label: {
       TrackRow(track: item.track)
          }
          .buttonStyle(.plain)
   .meloRow()
      }
      .onMove { player.moveInQueue(from: $0, to: $1) }
      .onDelete { player.removeFromQueue(at: $0) }
  } header: {
      HStack(spacing: 8) {
   SectionHeader(title: "À suivre").padding(.horizontal, -16)
          if player.isShuffled {
Image(systemName: "shuffle")
    .font(.mono(.caption, weight: .bold))
    .foregroundStyle(Palette.accent)
           .accessibilityLabel(Text("Lecture aléatoire activée"))
   }
      }
         }
     }
     .meloListStyle()
     .environment(\.editMode, .constant(.active)) // reorder handles always visible
     .navigationTitle("File d'attente")
     .navigationBarTitleDisplayMode(.inline)
     .toolbarBackground(Palette.background, for: .navigationBar)
     .toolbar {
         ToolbarItem(placement: .confirmationAction) {
      Button("OK") { dismiss() }
         }
     }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.background)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    QueueView()
        .meloEnvironment(environment)
        .onAppear { environment.playerViewModel.play(PreviewData.tracks) }
}
