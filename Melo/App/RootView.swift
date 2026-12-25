import SwiftUI

/// Tab bar + persistent mini player + full player presentation.
struct RootView: View {
    enum Tab: Hashable {
        case home, live, search, library, settings
    }

    @Environment(AppEnvironment.self) private var environment
    @Environment(PlayerViewModel.self) private var player
    @Environment(AppearanceSettings.self) private var appearance
    @State private var selectedTab: Tab = .home
    /// Theme received by a link or a QR code, waiting for the user's answer.
    @State private var receivedTheme: CustomTheme?
    @State private var linkError: String?

    /// Space reserved at the bottom of scroll views so the mini player never hides content.
    private static let miniPlayerInset: CGFloat = 68

    var body: some View {
        @Bindable var player = player
        @Bindable var environment = environment
        tabs
            .id(appearance.identity) // rebuilds the bars, whose fonts are set by UIKit
            .tint(appearance.resolvedAccent)
            .preferredColorScheme(appearance.theme.colorScheme)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: player.hasTrack)
            .fullScreenCover(isPresented: $player.isFullPlayerPresented) {
                // Presentations do not always inherit the environment: inject it again.
                FullPlayerView().meloEnvironment(environment)
            }
            // First launch. The notice counts as accepted once the steps are finished or skipped.
            .sheet(isPresented: Binding(get: { !environment.hasAcceptedDisclaimer }, set: { _ in })) {
                OnboardingView { tab in
                    if let tab { selectedTab = tab }
                    environment.hasAcceptedDisclaimer = true
                }
                .meloEnvironment(environment)
                .tint(appearance.resolvedAccent)
            }
            .onChange(of: player.track?.id, initial: true) { player.updateArtworkColor() }
            // Liked from the app: keep the lock screen button in sync.
            .onChange(of: player.isFavorite) { player.service.refreshLikeState() }
            .onOpenURL { open($0) }
            .modifier(ReceivedThemeAlerts(theme: $receivedTheme, error: $linkError))
            .alert(L("Bibliothèque illisible"), isPresented: $environment.showsStorageWarning) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(L("Melo n'a pas pu ouvrir ta bibliothèque. Tes données n'ont pas été effacées, mais rien de ce que tu ajoutes maintenant ne sera gardé. Ferme puis rouvre l'app. Si le message revient, ne désinstalle pas Melo : tu perdrais tes playlists."))
            }
    }

    private func open(_ url: URL) {
        guard ThemeSharing.isThemeLink(url) else { return }
        player.isFullPlayerPresented = false
        do {
            receivedTheme = try ThemeSharing.theme(from: url)
        } catch {
            linkError = error.localizedDescription
        }
    }

    /// iOS 26.1+: Liquid Glass tab bar, mini player as the glass bottom accessory,
    /// detached search tab. Older systems keep the classic bar + pinned mini player.
    @ViewBuilder private var tabs: some View {
        if #available(iOS 26.1, *) {
            glassTabs
        } else {
            classicTabs
        }
    }

    @available(iOS 26.1, *)
    private var glassTabs: some View {
        TabView(selection: $selectedTab) {
            SwiftUI.Tab("Accueil", systemImage: "house.fill", value: Tab.home) {
                HomeView(selectedTab: $selectedTab)
            }
            SwiftUI.Tab(L("En direct"), systemImage: "antenna.radiowaves.left.and.right", value: Tab.live) {
                LiveRadioView()
            }
            SwiftUI.Tab("Bibliothèque", systemImage: "square.stack.fill", value: Tab.library) {
                LibraryView()
            }
            SwiftUI.Tab("Réglages", systemImage: "gearshape.fill", value: Tab.settings) {
                SettingsView()
            }
            SwiftUI.Tab("Rechercher", systemImage: "magnifyingglass", value: Tab.search, role: .search) {
                SearchView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory(isEnabled: player.hasTrack) {
            MiniPlayerAccessory()
        }
    }

    private var classicTabs: some View {
        TabView(selection: $selectedTab) {
            tabContent(HomeView(selectedTab: $selectedTab))
                .tabItem { Label("Accueil", systemImage: "house.fill") }
                .tag(Tab.home)
            tabContent(SearchView())
                .tabItem { Label("Rechercher", systemImage: "magnifyingglass") }
                .tag(Tab.search)
            tabContent(LiveRadioView())
                .tabItem { Label(L("En direct"), systemImage: "antenna.radiowaves.left.and.right") }
                .tag(Tab.live)
            tabContent(LibraryView())
                .tabItem { Label("Bibliothèque", systemImage: "square.stack.fill") }
                .tag(Tab.library)
            tabContent(SettingsView())
                .tabItem { Label("Réglages", systemImage: "gearshape.fill") }
                .tag(Tab.settings)
        }
    }

    /// Each tab gets the mini player pinned above the tab bar.
    private func tabContent(_ content: some View) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                MiniPlayerView()
            }
    }
}

/// Nothing is added without the user's agreement.
private struct ReceivedThemeAlerts: ViewModifier {
    @Binding var theme: CustomTheme?
    @Binding var error: String?
    @Environment(AppearanceSettings.self) private var appearance

    func body(content: Content) -> some View {
        content
            .alert("Ajouter ce thème ?",
                   isPresented: Binding(get: { theme != nil }, set: { if !$0 { theme = nil } }),
                   presenting: theme) { theme in
                Button("Ajouter et utiliser") { appearance.apply(theme) }
                Button("Ajouter seulement") { appearance.save(theme) }
                Button("Annuler", role: .cancel) {}
            } message: { theme in
                Text(theme.name)
            }
            .alert("Thème illisible",
                   isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(error ?? "")
            }
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    RootView()
        .meloEnvironment(environment)
        .onAppear { environment.playerViewModel.play(PreviewData.tracks) }
}

extension View {
    /// Injects every dependency the views read from the environment.
    func meloEnvironment(_ environment: AppEnvironment) -> some View {
        self
            .environment(environment)
            .environment(environment.appearance)
            .environment(environment.playback)
            .environment(environment.offline)
            .environment(environment.library)
            .environment(environment.playerViewModel)
            .environment(environment.searchViewModel)
            .environment(environment.libraryViewModel)
            .environment(environment.homeViewModel)
            .modelContainer(environment.container)
    }
}
