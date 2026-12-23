import SwiftUI

struct AboutView: View {
    var body: some View {
        List {
            Section {
                VStack(spacing: 10) {
                    Image(systemName: "waveform.circle.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    Text("Melo").font(.title.bold())
                    Text("Version \(AppInfo.version)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical)
            }

            Section("Avertissement") {
                Text(AppInfo.disclaimer)
                Text("Melo lit la musique en streaming. Seuls les titres que tu choisis de télécharger sont gardés sur ton iPhone, et tu peux les supprimer à tout moment.")
                    .foregroundStyle(.secondary)
            }

            Section("Confidentialité") {
                Text("Tes favoris, playlists et ton historique restent sur ton iPhone. Melo n'a pas de compte et ne collecte aucune donnée personnelle.")
                    .foregroundStyle(.secondary)
            }

            Section("Logiciels libres") {
                Link(destination: AppInfo.youTubeKitURL) {
                    LabeledContent("YouTubeKit", value: "Licence MIT")
                }
            }
        }
        .navigationTitle("À propos")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Shown once at first launch. The user must acknowledge it.
struct DisclaimerView: View {
    let onAccept: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            VStack(spacing: 8) {
                Text("Bienvenue sur Melo")
                    .font(.largeTitle.bold())
                Text("Ta musique, en streaming ou hors ligne.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)

            Label {
                Text(AppInfo.disclaimer)
            } icon: {
                Image(systemName: "info.circle.fill").foregroundStyle(.tint)
            }
            .font(.callout)
            .padding()
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.background.secondary))

            Spacer()

            Button(action: onAccept) {
                Text("J'ai compris")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(24)
        .interactiveDismissDisabled()
    }
}

#Preview("À propos") {
    NavigationStack { AboutView() }
}

#Preview("Premier lancement") {
    DisclaimerView(onAccept: {})
}
