import SwiftUI

/// First launch: the notice to accept, then three short steps (theme, import, first song).
/// Every step after the notice can be skipped.
struct OnboardingView: View {
    enum Step: Int, CaseIterable {
        case notice, theme, playlist, listen
    }

    /// Called once, with the tab to open, or `nil` to stay on Home.
    private let onFinish: (RootView.Tab?) -> Void
    @Environment(AppEnvironment.self) private var environment
    @State private var step: Step
    @State private var isImporting = false

    init(startingAt step: Step = .notice, onFinish: @escaping (RootView.Tab?) -> Void) {
        _step = State(initialValue: step)
        self.onFinish = onFinish
    }

    var body: some View {
        Group {
            if step == .notice {
                DisclaimerView { go(to: .theme) }
            } else {
                VStack(spacing: 0) {
                    topBar
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) { content }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(20)
                    }
                    bottomBar
                }
                .background { ThemeBackground() }
            }
        }
        .interactiveDismissDisabled()
        .sheet(isPresented: $isImporting) {
            ImportPlaylistView().meloEnvironment(environment)
        }
    }

    // MARK: - Steps

    @ViewBuilder private var content: some View {
        switch step {
        case .notice:
            EmptyView()
        case .theme:
            heading(guideText("Choisis ton thème"),
                    guideText("Il change les couleurs, les formes et le lecteur. Tu pourras en changer à tout moment dans les réglages."))
            SkinPicker(showsOptions: false)
        case .playlist:
            ThemeEmblem(size: 96)
            heading(guideText("Importe une playlist"),
                    guideText("Colle un lien Spotify, Deezer, Apple Music, SoundCloud ou YouTube. Tu peux aussi le faire plus tard depuis la bibliothèque."))
            if hasPlaylist {
                Label(guideText("Playlist ajoutée à ta bibliothèque"), systemImage: "checkmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(Palette.accent)
            }
            actionButton(guideText("Importer une playlist"), symbol: "square.and.arrow.down", primary: !hasPlaylist) {
                isImporting = true
            }
        case .listen:
            ThemeEmblem(size: 96)
            heading(guideText("Lance ton premier titre"),
                    guideText("Cherche un titre ou un artiste, ou choisis une radio en direct. Ton accueil se remplira avec tes écoutes."))
            if hasPlaylist {
                actionButton(guideText("Ouvrir ma bibliothèque"), symbol: "square.stack.fill", primary: true) {
                    onFinish(.library)
                }
            }
            actionButton(guideText("Rechercher un titre"), symbol: "magnifyingglass", primary: !hasPlaylist) {
                onFinish(.search)
            }
            actionButton(guideText("Écouter une radio"), symbol: "antenna.radiowaves.left.and.right", primary: false) {
                onFinish(.live)
            }
        }
    }

    private var hasPlaylist: Bool { !environment.library.playlists.isEmpty }

    // MARK: - Parts

    private var topBar: some View {
        HStack {
            Text(guideText("Étape \(step.rawValue) sur \(Step.allCases.count - 1)"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Button(guideText("Passer")) { onFinish(nil) }
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var bottomBar: some View {
        HStack(spacing: 10) {
            if step != .theme {
                Button(guideText("Retour")) { move(by: -1) }
                    .buttonStyle(MeloButtonStyle(primary: false))
            }
            Spacer()
            Button(step == .listen ? guideText("Commencer") : guideText("Continuer")) {
                if step == .listen { onFinish(nil) } else { move(by: 1) }
            }
            .buttonStyle(MeloButtonStyle(primary: step != .listen))
        }
        .padding(20)
    }

    private func heading(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .meloHeading(.title2)
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(Palette.textSecondary)
        }
    }

    private func actionButton(_ title: String, symbol: String, primary: Bool,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) { Label(title, systemImage: symbol) }
            .buttonStyle(MeloButtonStyle(primary: primary))
    }

    // MARK: - Navigation

    private func move(by offset: Int) {
        if let next = Step(rawValue: step.rawValue + offset) { go(to: next) }
    }

    private func go(to next: Step) {
        withAnimation { step = next }
    }
}

#Preview {
    OnboardingView(startingAt: .theme) { _ in }
        .meloEnvironment(AppEnvironment.preview(withSampleData: false))
}
