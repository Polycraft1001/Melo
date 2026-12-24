import SwiftUI

/// Download, cancel or delete the local copy of one track. The store is passed explicitly:
/// menus do not always inherit the environment.
struct DownloadTrackButton: View {
    let track: Track
    let offline: OfflineStore

    var body: some View {
        // Files of the user are already on the device, and their server sends no HLS.
        if track.isDownloadable { button }
    }

    @ViewBuilder private var button: some View {
        switch offline.state(of: track.id) {
        case .none:
            Button { offline.download([track]) } label: {
                Label("Télécharger", systemImage: "arrow.down.circle")
            }
        case .failed:
            Button { offline.download([track]) } label: {
                Label("Relancer le téléchargement", systemImage: "arrow.clockwise.circle")
            }
        case .queued, .downloading:
            Button { offline.cancel([track.id]) } label: {
                Label("Annuler le téléchargement", systemImage: "xmark.circle")
            }
        case .downloaded:
            Button(role: .destructive) { offline.remove([track.id]) } label: {
                Label("Supprimer le téléchargement", systemImage: "trash.circle")
            }
        }
    }
}

/// Same actions for a whole list (playlist, liked tracks).
struct DownloadListButtons: View {
    private let tracks: [Track]
    private let offline: OfflineStore

    init(tracks: [Track], offline: OfflineStore) {
        self.tracks = tracks.filter(\.isDownloadable)
        self.offline = offline
    }

    var body: some View {
        let states = tracks.map { offline.state(of: $0.id) }
        let downloaded = states.filter { $0 == .downloaded }.count
        let inProgress = states.filter(\.isInProgress).count
        let missing = tracks.count - downloaded - inProgress
        if missing > 0 {
            Button { offline.download(tracks) } label: {
                Label(missing == tracks.count ? "Télécharger (hors ligne)" : "Télécharger le reste (\(missing))",
                      systemImage: "arrow.down.circle")
            }
        }
        if inProgress > 0 {
            Button { offline.cancel(tracks.map(\.id)) } label: {
                Label("Annuler les téléchargements (\(inProgress))", systemImage: "xmark.circle")
            }
        }
        if downloaded > 0 {
            Button(role: .destructive) {
                offline.remove(tracks.map(\.id).filter { offline.state(of: $0) == .downloaded })
            } label: {
                Label("Supprimer les téléchargements", systemImage: "trash.circle")
            }
        }
    }
}
