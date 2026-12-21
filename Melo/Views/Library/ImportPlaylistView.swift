import SwiftUI

/// Import a playlist from YouTube, Spotify, Deezer or a text list.
/// Flow: paste → read → match on YouTube Music (live progress) → preview & untick → save.
struct ImportPlaylistView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ImportViewModel?

    var body: some View {
        NavigationStack {
     Group {
  if let viewModel {
      ImportContent(viewModel: viewModel) { dismiss() }
  }
     }
     .background(Palette.background)
     .navigationTitle("Importer")
     .navigationBarTitleDisplayMode(.inline)
     .toolbar {
  ToolbarItem(placement: .cancellationAction) {
      Button("Fermer") { viewModel?.cancel(); dismiss() }
  }
     }
        }
 .task {
     if viewModel == nil {
  viewModel = ImportViewModel(source: environment.source, library: environment.library)
     }
 }
    }
}

private struct ImportContent: View {
    @Bindable var viewModel: ImportViewModel
    let close: () -> Void
    @FocusState private var inputFocused: Bool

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
  Text("// ERREUR").font(.mono(.caption, weight: .bold)).tracking(2).foregroundStyle(Palette.accent)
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
      Text("// SOURCE").font(.mono(.caption, weight: .bold)).tracking(2).foregroundStyle(Palette.accent)
      Text("Colle un lien de playlist YouTube, YouTube Music, Spotify ou Deezer, ou une liste de titres (un par ligne, « Artiste - Titre »).")
   .font(.subheadline)
   .foregroundStyle(Palette.textSecondary)
  }

  TextEditor(text: $viewModel.input)
      .font(.mono(.footnote))
      .scrollContentBackground(.hidden)
      .focused($inputFocused)
      .frame(minHeight: 140)
      .padding(8)
      .meloPanel(highlighted: inputFocused, fill: Palette.field)
      .overlay(alignment: .topLeading) {
   if viewModel.input.isEmpty {
       Text("https://open.spotify.com/playlist/…")
    .font(.mono(.footnote))
    .foregroundStyle(Palette.textSecondary.opacity(0.6))
    .padding(14)
    .allowsHitTesting(false)
   }
      }

  HStack {
      if let name = viewModel.detectedSourceName {
   Label {
Text(name).font(.mono(.caption, weight: .semibold)).textCase(.uppercase)
   } icon: {
       Rectangle().fill(Palette.accent).frame(width: 6, height: 6)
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
      Text("// LIMITES").font(.mono(.caption2, weight: .bold)).tracking(2).foregroundStyle(Palette.textSecondary)
      Text("Spotify : playlists et albums publics, 100 premiers titres. Les mix personnels (Daily Mix, Découvertes de la semaine) ne sont pas accessibles. Deezer : playlists publiques.")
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
      Rectangle().fill(Palette.borderSoft)
      if let fraction {
   Rectangle().fill(Palette.accent)
       .frame(width: proxy.size.width * fraction)
.shadow(color: Palette.glow, radius: 4)
       .animation(.easeOut(duration: 0.2), value: fraction)
      } else {
   ScanningBar(width: proxy.size.width)
      }
  }
     }
     .frame(height: 2)
     if let detail { Text(detail).font(.mono(.caption)).foregroundStyle(Palette.textSecondary) }
     Button("Annuler") { viewModel.cancel() }.buttonStyle(MeloButtonStyle(primary: false))
 }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var previewStep: some View {
        VStack(spacing: 0) {
     VStack(alignment: .leading, spacing: 10) {
  TextField("Nom de la playlist", text: $viewModel.playlistName)
      .font(.headline)
      .padding(10)
      .meloPanel(fill: Palette.field)
  Text("\(viewModel.foundCount) titres trouvés sur \(viewModel.matches.count) · \(viewModel.selectedTracks.count) sélectionnés")
      .font(.mono(.caption))
      .foregroundStyle(Palette.textSecondary)
  if viewModel.mayBeTruncated {
      Text("Spotify n'affiche publiquement que les 100 premiers titres : la suite n'a pas pu être lue.")
   .font(.footnote)
   .foregroundStyle(Palette.accent)
  }
     }
     .padding(16)

     matchList

     Button {
  if viewModel.save() != nil { close() }
     } label: {
  Text("Créer la playlist (\(viewModel.selectedTracks.count))").frame(maxWidth: .infinity)
     }
     .buttonStyle(MeloButtonStyle())
     .disabled(viewModel.selectedTracks.isEmpty)
     .padding(16)
 }
    }

    private var matchList: some View {
        List(viewModel.matches) { match in
     MatchRow(match: match) { viewModel.toggle(match.id) }
  .meloRow()
        }
        .meloListStyle()
    }
}

private struct MatchRow: View {
    let match: ImportMatch
    let toggle: () -> Void

    var body: some View {
 Button(action: toggle) {
     HStack(spacing: 12) {
  Image(systemName: match.isSelected ? "checkmark.square.fill" : "square")
      .font(.title3)
      .foregroundStyle(match.isSelected ? Palette.accent : Palette.textSecondary)
  ArtworkView(url: match.track?.artworkURL, size: 44, cornerStyle: .square)
  VStack(alignment: .leading, spacing: 2) {
      Text(match.wanted.title).font(.subheadline.weight(.semibold)).lineLimit(1)
      Text(match.wanted.artist).font(.mono(.caption2)).foregroundStyle(Palette.textSecondary).lineLimit(1)
      matchLine
  }
  Spacer(minLength: 0)
     }
     .contentShape(Rectangle())
 }
 .buttonStyle(.plain)
 .disabled(match.track == nil)
        .accessibilityAddTraits(match.isSelected ? .isSelected : [])
    }

    @ViewBuilder private var matchLine: some View {
 switch match.confidence {
        case .good:
     Text("→ \(match.track?.title ?? "") · \(match.track?.artistName ?? "")")
  .font(.mono(.caption2)).foregroundStyle(.green).lineLimit(1)
        case .unsure:
     Text("? \(match.track?.title ?? "") · \(match.track?.artistName ?? "")")
  .font(.mono(.caption2)).foregroundStyle(.orange).lineLimit(1)
        case .none:
     Text(match.failed ? "× erreur réseau" : "× introuvable")
  .font(.mono(.caption2)).foregroundStyle(Palette.accent)
 }
    }
}

#Preview {
    ImportPlaylistView()
 .meloEnvironment(AppEnvironment.preview())
}
