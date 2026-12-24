import SwiftUI

/// The year in animated pages, in the style of the theme.
struct YearReviewView: View {
    private enum Page: Int, CaseIterable, Identifiable {
        case intro, time, artist, tracks, habits, end
        var id: Self { self }
    }

    private struct SharedImage: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    @Environment(LibraryRepository.self) private var library
    @Environment(PlayerViewModel.self) private var player
    @Environment(\.colorScheme) private var colorScheme
    @State private var page = Page.intro
    @State private var recap: ListeningRecap?
    @State private var sharedImage: SharedImage?

    static var year: Int { Calendar.current.component(.year, from: .now) }

    var body: some View {
        Group {
            if let recap {
                if recap.playCount == 0 {
                    StateView(kind: .empty(symbol: "sparkles", title: LocalizedStringKey(L("Pas encore d'écoute cette année."))))
                } else {
                    pages(recap)
                }
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ThemeBackground() }
        .navigationTitle(L("Ton année \(String(Self.year))"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard recap == nil else { return }
            recap = ListeningRecap.make(library.plays(since: ListeningRecap.Period.year.start(now: .now)), period: .year)
        }
        .sheet(item: $sharedImage) { ShareSheet(items: [$0.image]).ignoresSafeArea() }
    }

    private func pages(_ recap: ListeningRecap) -> some View {
        TabView(selection: $page) {
            ForEach(Page.allCases) { item in
                VStack(spacing: 18) { content(item, recap) }
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                    .padding(.bottom, 40)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .modifier(PageEntrance(isShown: page == item))
                    .tag(item)
            }
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .always))
    }

    @ViewBuilder private func content(_ page: Page, _ recap: ListeningRecap) -> some View {
        switch page {
        case .intro:
            ThemeEmblem(size: 180)
            Text(verbatim: String(Self.year)).font(.system(size: 84, weight: .black, design: Theme.skin.fontDesign))
                .foregroundStyle(Palette.accent)
            Text(L("Ton année en musique")).meloHeading(.title2)
            caption(L("Balaye pour commencer"))
        case .time:
            caption(L("Tu as écouté environ"))
            CountingNumber(value: Int(recap.listeningTime / 60), isShown: self.page == .time)
            Text(L("minutes de musique")).meloHeading(.title2)
            caption(L("\(recap.playCount) écoutes de \(recap.distinctTracks) titres différents"))
        case .artist:
            if let top = recap.topArtists.first {
                caption(L("Ton artiste de l'année"))
                Image(systemName: "crown.fill").font(.system(size: 64)).foregroundStyle(Palette.accent)
                Text(verbatim: top.item).font(.system(size: 48, weight: .bold, design: Theme.skin.fontDesign))
                    .minimumScaleFactor(0.5)
                caption(L("\(top.count) écoutes"))
                ForEach(Array(recap.topArtists.dropFirst().enumerated()), id: \.offset) { index, ranked in
                    Text(verbatim: "\(index + 2). \(ranked.item)").font(.melo(.headline)).lineLimit(1)
                }
            }
        case .tracks:
            Text(L("Tes titres de l'année")).meloHeading(.title2)
            VStack(spacing: 12) {
                ForEach(Array(recap.topTracks.enumerated()), id: \.offset) { index, ranked in
                    HStack(spacing: 12) {
                        Text(verbatim: "\(index + 1)").font(.melo(.title2, weight: .bold)).foregroundStyle(Palette.accent)
                            .frame(width: 28)
                        ArtworkView(url: ranked.item.artworkURL, size: 54)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: ranked.item.title).font(.body.weight(.semibold))
                            Text(verbatim: ranked.item.artistName).font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
                        }
                        .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(16)
            .meloPanel()
            Button(L("Écouter")) { player.play(recap.topTracks.map(\.item)) }.buttonStyle(MeloButtonStyle())
        case .habits:
            if let hour = recap.busiestHour {
                Image(systemName: (7..<20).contains(hour) ? "sun.max.fill" : "moon.stars.fill")
                    .font(.system(size: 72)).foregroundStyle(Palette.accent)
                caption(L("Ton heure préférée"))
                Text(verbatim: "\(hour) h").font(.system(size: 64, weight: .bold, design: Theme.skin.fontDesign))
            }
            caption(L("Ta plus longue série"))
            Text(L("\(recap.longestStreak) j d'affilée")).meloHeading(.title)
        case .end:
            ThemeEmblem(size: 120)
            Text(L("À l'année prochaine !")).meloHeading(.title)
            caption(L("\(recap.distinctArtists) artistes t'ont accompagné."))
            Button(L("Partager mon année")) {
                sharedImage = RecapShareCard.image(recap: recap, period: .year, colorScheme: colorScheme)
                    .map { SharedImage(image: $0) }
            }
            .buttonStyle(MeloButtonStyle())
        }
    }

    private func caption(_ text: String) -> some View {
        Text(text).font(.melo(.headline)).foregroundStyle(Palette.textSecondary)
    }
}

/// The page grows and appears when it becomes the current one.
private struct PageEntrance: ViewModifier {
    let isShown: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let isVisible = isShown || reduceMotion
        content
            .opacity(isVisible ? 1 : 0)
            .scaleEffect(isVisible ? 1 : 0.8)
            .offset(y: isVisible ? 0 : 40)
            .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.75), value: isShown)
    }
}

/// Number that rolls up from 0.
private struct CountingNumber: View {
    let value: Int
    let isShown: Bool
    @State private var displayed = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(displayed, format: .number)
            .font(.system(size: 72, weight: .black, design: Theme.skin.fontDesign))
            .foregroundStyle(Palette.accent)
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .contentTransition(.numericText(value: Double(displayed)))
            .onChange(of: isShown, initial: true) { _, shown in
                withAnimation(reduceMotion ? nil : .easeOut(duration: 1.2)) { displayed = shown ? value : 0 }
            }
            .accessibilityLabel(Text(value, format: .number))
    }
}

#Preview {
    NavigationStack { YearReviewView() }.meloEnvironment(AppEnvironment.preview())
}
