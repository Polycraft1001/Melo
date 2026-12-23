import SwiftUI

/// Import a playlist from YouTube, Spotify, Deezer, Apple Music, SoundCloud or a text/CSV list.
/// Flow: paste → read → match on YouTube Music (live progress) → preview & untick → save.
struct ImportPlaylistView: View {
    /// Existing imported playlist to synchronise (re-read its link, add only new tracks).
    var syncing: StoredPlaylist?
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ImportViewModel?
    @State private var runner = ImportBackgroundRunner()

    var body: some View {
        NavigationStack {
     Group {
         if let viewModel {
      ImportContent(viewModel: viewModel) { dismiss() }
  }
     }
     .background { ThemeBackground() }
     .navigationTitle(syncing == nil ? "Importer" : "Synchroniser")
     .navigationBarTitleDisplayMode(.inline)
     .toolbar {
  ToolbarItem(placement: .cancellationAction) {
      Button("Fermer") { viewModel?.cancel(); runner.end(); dismiss() }
         }
     }
        }
 .task {
     if viewModel == nil {
         let model = ImportViewModel(source: environment.source, library: environment.library,
         cache: .shared, syncing: syncing)
         model.onMatchingStarted = { [runner] in runner.begin() }
  model.onMatchingFinished = { [runner] name, found, total in
      runner.finished(name: name, found: found, total: total)
  }
  viewModel = model
  // Synchronising starts at once: the link is already known.
  if model.isSyncing { model.start() }
     }
        }
    }
}

private struct ImportContent: View {
    @Bindable var viewModel: ImportViewModel
    let close: () -> Void
    @FocusState private var inputFocused: Bool
    @State private var replacing: ImportMatch?

    var body: some View {
        switch viewModel.phase {
        case .input: inputStep
 case .reading: progressStep(title: "Lecture de la playlist", detail: nil, fraction: nil)
        case .matching(let done, let total):
     VStack(spacing: 0) {
  progressStep(title: "Recherche sur YouTube Music",
        detail: "\(done) / \(total)", fraction: total == 0 ? nil : Double(done) / Double(total))
      .frame(height: 170)
         matchList
     }
        case .preview: previewStep
        case .failed(let message):
     VStack(spacing: 18) {
         Text("Erreur").font(.melo(.caption, weight: .bold)).foregroundStyle(Palette.accent)
         Text(message).multilineTextAlignment(.center).foregroundStyle(Palette.textSecondary)
  Button("Réessayer") { viewModel.start() }.buttonStyle(MeloButtonStyle())
  Button("Modifier le lien") { viewModel.reset() }.buttonStyle(MeloButtonStyle(primary: false))
     }
            .padding(24)
     .frame(maxWidth: .infinity, maxHeight: .infinity)
 }
    }

    // MARK: - Steps

    private var inputStep: some View {
 ScrollView {
     VStack(alignment: .leading, spacing: 20) {
  VStack(alignment: .leading, spacing: 6) {
      Text("Source").font(.melo(.caption, weight: .bold)).foregroundStyle(Palette.accent)
      Text("Colle un lien de playlist YouTube, YouTube Music, Spotify, Deezer, Apple Music ou SoundCloud, ou une liste de titres (un par ligne, « Artiste - Titre »).")
          .font(.subheadline)
   .foregroundStyle(Palette.textSecondary)
  }

  TextEditor(text: $viewModel.input)
      .font(.melo(.footnote))
      .scrollContentBackground(.hidden)
      .focused($inputFocused)
      .frame(minHeight: 140)
      .padding(8)
      .meloPanel(highlighted: inputFocused, fill: Palette.field)
      .overlay(alignment: .topLeading) {
          if viewModel.input.isEmpty {
       Text("https://open.spotify.com/playlist/…")
    .font(.melo(.footnote))
    .foregroundStyle(Palette.textSecondary.opacity(0.6))
           .padding(14)
    .allowsHitTesting(false)
          }
      }

         HStack {
      if let name = viewModel.detectedSourceName {
   Label {
       Text(name).font(.melo(.caption, weight: .semibold))
   } icon: {
ThemeMark().fill(Palette.accent).frame(width: 6, height: 11)
   }
   .foregroundStyle(Palette.accent)
      }
      Spacer()
      Button {
   viewModel.input = UIPasteboard.general.string ?? viewModel.input
      } label: {
          Label("Coller", systemImage: "doc.on.clipboard")
      }
      .buttonStyle(MeloButtonStyle(primary: false))
         }

         Button {
      inputFocused = false
      viewModel.start()
         } label: {
      Text("Analyser").frame(maxWidth: .infinity)
         }
  .buttonStyle(MeloButtonStyle())
  .disabled(viewModel.detectedSourceName == nil)

         VStack(alignment: .leading, spacing: 6) {
      Text("Limites").font(.melo(.caption2, weight: .bold)).foregroundStyle(Palette.textSecondary)
      Text("Spotify et Apple Music : playlists et albums publics. Deezer et SoundCloud : playlists publiques. Les mix personnels de Spotify (Daily Mix, Découvertes de la semaine) ne sont pas accessibles.")
          .font(.footnote)
          .foregroundStyle(Palette.textSecondary)
         }
            }
     .padding(16)
 }
        .scrollDismissesKeyboard(.interactively)
    }

    private func progressStep(title: LocalizedStringKey, detail: String?, fraction: Double?) -> some View {
        VStack(spacing: 14) {
     HStack(spacing: 8) {
  LoadingDots().foregroundStyle(Palette.accent)
  Text(title).meloHeading(.footnote)
     }
     GeometryReader { proxy in
  ZStack(alignment: .leading) {
      Capsule().fill(Palette.borderSoft)
      if let fraction {
          Capsule().fill(Palette.accent)
       .frame(width: proxy.size.width * fraction)
       .animation(.easeOut(duration: 0.2), value: fraction)
      } else {
   ScanningBar(width: proxy.size.width)
      }
  }
     }
     .frame(height: 2)
     if let detail { Text(detail).font(.melo(.caption)).foregroundStyle(Palette.textSecondary) }
     Button("Annuler") { viewModel.cancel() }.buttonStyle(MeloButtonStyle(primary: false))
        }
 .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var previewStep: some View {
 VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
         Picker("Destination", selection: $viewModel.targetPlaylistID) {
      Text("Nouvelle playlist").tag(UUID?.none)
      ForEach(viewModel.existingPlaylists, id: \.playlistID) { playlist in
          Text(playlist.name).tag(UUID?.some(playlist.playlistID))
      }
         }
  .pickerStyle(.menu)
         .tint(Palette.accent)
  .disabled(viewModel.isSyncing)
  if viewModel.targetPlaylistID == nil {
      TextField("Nom de la playlist", text: $viewModel.playlistName)
   .font(.headline)
   .padding(10)
          .meloPanel(fill: Palette.field)
         }
         Text("\(viewModel.foundCount) titres trouvés sur \(viewModel.matches.count) · \(viewModel.selectedTracks.count) sélectionnés")
      .font(.melo(.caption))
      .foregroundStyle(Palette.textSecondary)
         if viewModel.cachedCount > 0 {
      Text("\(viewModel.cachedCount) déjà connus (sans recherche)")
   .font(.melo(.caption2))
   .foregroundStyle(Palette.textSecondary)
  }
  // Only when reading past the first 100 tracks failed.
  if viewModel.mayBeTruncated {
      Text("Seuls les 100 premiers titres ont pu être lus sur Spotify. Réessaie plus tard pour avoir la suite.")
          .font(.footnote)
          .foregroundStyle(Palette.accent)
         }
     }
     .padding(16)

     matchList

     Button {
         if viewModel.save() != nil { close() }
            } label: {
         Text(saveTitle).frame(maxWidth: .infinity)
            }
     .buttonStyle(MeloButtonStyle())
     .disabled(viewModel.targetPlaylistID == nil ? viewModel.selectedTracks.isEmpty : viewModel.newTrackCount == 0)
     .padding(16)
        }
    }

    private var saveTitle: String {
        guard viewModel.targetPlaylistID != nil else {
     return String(localized: "Créer la playlist (\(viewModel.selectedTracks.count))")
        }
 let skipped = viewModel.selectedTracks.count - viewModel.newTrackCount
        return skipped > 0
     ? String(localized: "Ajouter \(viewModel.newTrackCount) titres (\(skipped) déjà présents)")
     : String(localized: "Ajouter \(viewModel.newTrackCount) titres")
    }

    private var matchList: some View {
        List(viewModel.matches) { match in
     MatchRow(match: match, toggle: { viewModel.toggle(match.id) }, change: { replacing = match })
  .meloRow()
 }
        .meloListStyle()
        .sheet(item: $replacing) { match in
     ReplaceMatchSheet(match: match, viewModel: viewModel)
        }
    }
}

/// Manual choice of the YouTube Music track for one imported row.
private struct ReplaceMatchSheet: View {
    let match: ImportMatch
    let viewModel: ImportViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [Track] = []
    @State private var state: LoadState = .loading

    enum LoadState: Equatable { case loading, loaded, failed }

    var body: some View {
        NavigationStack {
     VStack(spacing: 0) {
         VStack(alignment: .leading, spacing: 8) {
      Text("Recherché : \(match.wanted.searchQuery)")
   .font(.melo(.caption))
   .foregroundStyle(Palette.textSecondary)
   .lineLimit(2)
      TextField("Autre recherche", text: $query)
   .textInputAutocapitalization(.never)
   .submitLabel(.search)
   .onSubmit { Task { await load() } }
          .padding(10)
   .meloPanel(fill: Palette.field)
  }
         .padding(16)
  content
     }
     .background { ThemeBackground() }
     .navigationTitle("Choisir le titre")
     .navigationBarTitleDisplayMode(.inline)
     .toolbar {
  ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
     }
 }
        .task { await load() }
    }

    @ViewBuilder private var content: some View {
        switch state {
        case .loading:
     ProgressView().frame(maxHeight: .infinity)
        case .failed:
     VStack(spacing: 12) {
  Text("La recherche a échoué. Vérifie ta connexion.").foregroundStyle(Palette.textSecondary)
  Button("Réessayer") { Task { await load() } }.buttonStyle(MeloButtonStyle(primary: false))
     }
     .frame(maxHeight: .infinity)
        case .loaded where results.isEmpty:
     Text("Aucun résultat.").foregroundStyle(Palette.textSecondary).frame(maxHeight: .infinity)
        case .loaded:
     List(results) { track in
  Button {
      viewModel.replace(match.id, with: track)
      dismiss()
  } label: {
      HStack(spacing: 12) {
   ArtworkView(url: track.artworkURL, size: 44, cornerStyle: .square)
          VStack(alignment: .leading, spacing: 2) {
       Text(track.title).font(.subheadline.weight(.semibold)).lineLimit(1)
       Text([track.artistName, track.formattedDuration].compactMap { $0 }.joined(separator: " · "))
           .font(.melo(.caption2)).foregroundStyle(Palette.textSecondary).lineLimit(1)
   }
   Spacer(minLength: 0)
          if track.id == match.track?.id {
       Image(systemName: "checkmark").foregroundStyle(Palette.accent)
   }
      }
      .contentShape(Rectangle())
  }
  .buttonStyle(.plain)
         .meloRow()
            }
     .meloListStyle()
        }
    }

    private func load() async {
        state = .loading
 do {
     results = try await viewModel.candidates(for: match.id, query: query)
     state = .loaded
 } catch {
     state = .failed
        }
    }
}

private struct MatchRow: View {
    let match: ImportMatch
    let toggle: () -> Void
    let change: () -> Void

    var body: some View {
 HStack(spacing: 8) {
            Button(action: toggle) {
         HStack(spacing: 12) {
      Image(systemName: match.isSelected ? "checkmark.square.fill" : "square")
          .font(.title3)
   .foregroundStyle(match.isSelected ? Palette.accent : Palette.textSecondary)
      ArtworkView(url: match.track?.artworkURL, size: 44, cornerStyle: .square)
      VStack(alignment: .leading, spacing: 2) {
   Text(match.wanted.title).font(.subheadline.weight(.semibold)).lineLimit(1)
          Text(match.wanted.artist).font(.melo(.caption2)).foregroundStyle(Palette.textSecondary).lineLimit(1)
          matchLine
      }
      Spacer(minLength: 0)
         }
         .contentShape(Rectangle())
     }
     .buttonStyle(.plain)
     .disabled(match.track == nil)
     .accessibilityAddTraits(match.isSelected ? .isSelected : [])

     Button(action: change) {
  Image(systemName: match.confidence == .good ? "arrow.triangle.2.circlepath" : "magnifyingglass")
      .font(.body.weight(.semibold))
      .foregroundStyle(match.confidence == .good ? Palette.textSecondary : Palette.accent)
      .frame(width: 36, height: 36)
      .contentShape(Rectangle())
     }
     .buttonStyle(.plain)
     .accessibilityLabel("Choisir un autre titre")
        }
    }

    @ViewBuilder private var matchLine: some View {
        switch match.confidence {
        case .good:
     Text("→ \(match.track?.title ?? "") · \(match.track?.artistName ?? "")")
  .font(.melo(.caption2)).foregroundStyle(.green).lineLimit(1)
        case .unsure:
     Text("? \(match.track?.title ?? "") · \(match.track?.artistName ?? "")")
  .font(.melo(.caption2)).foregroundStyle(.orange).lineLimit(1)
        case .none:
            Text(match.failed ? "× erreur réseau" : "× introuvable")
  .font(.melo(.caption2)).foregroundStyle(Palette.accent)
        }
    }
}

#Preview {
    ImportPlaylistView()
 .meloEnvironment(AppEnvironment.preview())
}
