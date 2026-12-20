import SwiftUI

struct HistoryView: View {
    @Environment(LibraryViewModel.self) private var library
    @Environment(PlayerViewModel.self) private var player
    @State private var isConfirmingClear = false

    var body: some View {
 Group {
     if library.library.history.isEmpty {
  StateView(kind: .empty(symbol: "clock", title: "Historique vide",
    message: "Les titres écoutés plus de quelques secondes apparaîtront ici."))
     } else {
  List {
      ForEach(library.historyByDay, id: \.day) { group in
   Section {
ForEach(group.entries) { entry in
    HistoryRow(entry: entry) {
 library.removeHistory([entry])
    }
}
   } header: {
Text(Self.dayTitle(group.day))
   }
      }
  }
  .listStyle(.plain)
     }
 }
 .navigationTitle("Historique")
 .toolbar {
     if !library.library.history.isEmpty {
  Button("Effacer", role: .destructive) { isConfirmingClear = true }
     }
 }
 .confirmationDialog("Effacer tout l'historique ?", isPresented: $isConfirmingClear, titleVisibility: .visible) {
     Button("Effacer l'historique", role: .destructive) { library.clearHistory() }
 }
    }

    private static func dayTitle(_ day: Date) -> String {
 let calendar = Calendar.current
        if calendar.isDateInToday(day) { return String(localized: "Aujourd'hui") }
 if calendar.isDateInYesterday(day) { return String(localized: "Hier") }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }
}

private struct HistoryRow: View {
    let entry: HistoryEntry
    let onRemove: () -> Void

    @Environment(PlayerViewModel.self) private var player

    var body: some View {
 let track = entry.track
 let time = entry.playedAt.formatted(date: .omitted, time: .shortened)
 let subtitle = "\(track.artistName) · \(time)"
 return Button { player.play([track]) } label: {
     TrackRow(track: track, subtitleOverride: subtitle)
 }
 .buttonStyle(.plain)
 .trackActions(track, removal: ("Retirer de l'historique", onRemove))
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    NavigationStack { HistoryView() }
        .environment(environment.appearance)
 .environment(environment.playerViewModel)
 .environment(environment.libraryViewModel)
 .environment(environment.library)
}
