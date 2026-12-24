import SwiftUI

/// "Minuterie" submenu of the full player.
struct SleepTimerMenu: View {
    let service: PlayerService
    /// Opens `SleepTimerSheet` (a menu cannot present a sheet itself).
    let chooseCustom: () -> Void

    /// A live station has no end.
    private var choices: [SleepTimer.Choice] {
        service.isLive ? SleepTimer.Choice.presets.filter { $0 != .endOfTrack } : SleepTimer.Choice.presets
    }

    var body: some View {
        Menu {
            if let timer = service.sleepTimer {
                // A menu is a snapshot: the remaining time is the one at opening.
                Text(timer.remainingText())
                Button(role: .destructive) { service.setSleepTimer(nil) } label: {
                    Label("Désactiver", systemImage: "xmark")
                }
                Divider()
            }
            ForEach(choices) { choice in
                Button(choice.label) { service.setSleepTimer(choice) }
            }
            Button("Autre durée…", action: chooseCustom)
        } label: {
            Label(service.sleepTimer == nil ? "Minuterie de veille" : "Minuterie (active)",
                  systemImage: service.sleepTimer == nil ? "moon.zzz" : "moon.zzz.fill")
        }
    }
}

/// Free duration, from 1 minute to 11 h 59.
struct SleepTimerSheet: View {
    let service: PlayerService
    @Environment(\.dismiss) private var dismiss
    @State private var hours = 1
    @State private var minutes = 30

    private var total: Int { hours * 60 + minutes }

    var body: some View {
        NavigationStack {
            HStack(spacing: 0) {
                Picker("Heures", selection: $hours) {
                    ForEach(0..<12, id: \.self) { Text("\($0) h").tag($0) }
                }
                Picker("Minutes", selection: $minutes) {
                    ForEach(0..<60, id: \.self) { Text("\($0) min").tag($0) }
                }
            }
            .pickerStyle(.wheel)
            .padding(.horizontal)
            .navigationTitle("Minuterie de veille")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Démarrer") {
                        service.setSleepTimer(.minutes(total))
                        dismiss()
                    }
                    .disabled(total == 0)
                }
            }
        }
        .presentationDetents([.height(320)])
    }
}
