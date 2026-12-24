import SwiftUI

/// Choice of the playlist, then the game.
struct BlindTestView: View {
    @Environment(LibraryRepository.self) private var library

    var body: some View {
        let favorites = library.favorites.map(\.track)
        let playlists = library.playlists.filter { BlindTest.playable($0.tracks).count >= BlindTest.choiceCount }
        let hasFavorites = BlindTest.playable(favorites).count >= BlindTest.choiceCount
        List {
            Text(L("Écoute un extrait et retrouve le titre parmi 4 propositions."))
                .font(.subheadline).foregroundStyle(Palette.textSecondary).meloRow()
            if hasFavorites {
                NavigationLink { BlindTestGameView(tracks: favorites) } label: {
                    HStack(spacing: 12) {
                        LikedArtwork(size: 52)
                        Text("Titres likés").font(.body.weight(.semibold))
                    }
                }
                .meloRow()
            }
            ForEach(playlists) { playlist in
                NavigationLink { BlindTestGameView(tracks: playlist.tracks) } label: { PlaylistRow(playlist: playlist) }
                    .meloRow()
            }
            if !hasFavorites, playlists.isEmpty {
                Text(L("Il faut une playlist d'au moins 4 titres différents.")).foregroundStyle(Palette.textSecondary).meloRow()
            }
        }
        .meloListStyle()
        .navigationTitle("Blind test")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BlindTestGameView: View {
    let tracks: [Track]

    @Environment(AppEnvironment.self) private var environment
    @Environment(AppearanceSettings.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    @State private var game: BlindTestGame?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let game { content(game) } else { ProgressView() }
            }
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .background { ThemeBackground() }
        .navigationTitle("Blind test")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard game == nil else { return }
            environment.player.pause()
            let new = BlindTestGame(tracks: tracks, source: environment.source, offline: environment.offline)
            game = new
            new.start()
        }
        .onDisappear {
            game?.stop()
            game = nil
        }
    }

    @ViewBuilder private func content(_ game: BlindTestGame) -> some View {
        switch game.phase {
        case .finished: result(game)
        case .failed:
            StateView(kind: .error(L("Aucun extrait n'a pu être lu. Vérifie ta connexion."), retry: { game.start() }))
        case .loading, .playing, .answered:
            if let question = game.question { round(game, question) }
        }
    }

    @ViewBuilder private func round(_ game: BlindTestGame, _ question: BlindTestQuestion) -> some View {
        let given: String?? = if case .answered(let id) = game.phase { .some(id) } else { .none }
        let isAnswered = given != nil
        HStack {
            Text(L("Question \(game.index + 1) sur \(game.questions.count)"))
            Spacer()
            Text(L("Score : \(game.score)"))
        }
        .font(.melo(.subheadline, weight: .bold))
        .foregroundStyle(Palette.textSecondary)

        ZStack {
            // The cover would give the answer away.
            if isAnswered {
                ArtworkView(url: question.answer.artworkURL, size: 200)
            } else if game.phase == .loading {
                ProgressView().controlSize(.large)
            } else {
                Circle().stroke(Palette.elevated, lineWidth: 12)
                Circle()
                    .trim(from: 0, to: game.remaining / BlindTestGame.extractLength)
                    .stroke(Palette.accent, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(verbatim: "\(Int(game.remaining.rounded(.up)))")
                    .font(.system(size: 64, weight: .bold, design: Theme.skin.fontDesign))
                    .monospacedDigit()
            }
        }
        .frame(width: 200, height: 200)
        .padding(.vertical, 8)

        VStack(spacing: 10) {
            ForEach(question.choices) { choice in
                Button { game.answer(choice) } label: {
                    choiceLabel(choice, isAnswered: isAnswered, isRight: choice.id == question.answer.id,
                                isGiven: (given ?? nil) == choice.id)
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(game.phase != .playing)
            }
        }
        .meloHaptic(isAnswered, enabled: appearance.hapticsEnabled)

        if isAnswered {
            if (given ?? nil) == nil {
                Text(L("Temps écoulé !")).font(.melo(.headline, weight: .bold)).foregroundStyle(.orange)
            }
            Button(game.index + 1 < game.questions.count ? L("Question suivante") : L("Voir le résultat")) { game.next() }
                .buttonStyle(MeloButtonStyle())
        }
    }

    private func choiceLabel(_ track: Track, isAnswered: Bool, isRight: Bool, isGiven: Bool) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: track.title).font(.body.weight(.semibold))
                Text(verbatim: track.artistName).font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            if isAnswered, isRight {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).accessibilityLabel(Text(L("Bonne réponse")))
            } else if isAnswered, isGiven {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.red).accessibilityLabel(Text(L("Mauvaise réponse")))
            }
        }
        .foregroundStyle(.primary)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .meloPanel(highlighted: isAnswered && isRight)
        .contentShape(Rectangle())
    }

    @ViewBuilder private func result(_ game: BlindTestGame) -> some View {
        ThemeEmblem(size: 120).padding(.top, 24)
        Text(verbatim: "\(game.score) / \(game.playedCount)")
            .font(.system(size: 56, weight: .bold, design: Theme.skin.fontDesign))
            .foregroundStyle(Palette.accent)
        Text(game.score == game.playedCount ? L("Sans faute !")
             : game.score * 2 >= game.playedCount ? L("Bien joué !") : L("Tu feras mieux la prochaine fois."))
            .meloHeading(.title3)
        Button(L("Rejouer")) { game.start() }.buttonStyle(MeloButtonStyle())
        Button(L("Terminer")) { dismiss() }.buttonStyle(MeloButtonStyle(primary: false))
    }
}

#Preview {
    NavigationStack { BlindTestView() }.meloEnvironment(AppEnvironment.preview())
}
