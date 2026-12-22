import SwiftUI

/// "Minuterie" submenu of the full player.
struct SleepTimerMenu: View {
    let service: PlayerService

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
     ForEach(SleepTimer.Choice.presets) { choice in
  Button(choice.label) { service.setSleepTimer(choice) }
     }
        } label: {
     Label(service.sleepTimer == nil ? "Minuterie de veille" : "Minuterie (active)",
    systemImage: service.sleepTimer == nil ? "moon.zzz" : "moon.zzz.fill")
        }
    }
}
