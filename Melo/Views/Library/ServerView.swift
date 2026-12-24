import SwiftUI

/// "Mon serveur": login, then the catalogue of the user's Navidrome or Jellyfin server.
struct ServerView: View {
    private let store = ServerStore.shared

    var body: some View {
        Group {
            if let account = store.account {
                ServerCatalogue(client: account.client).id(account)
            } else {
                ServerLoginForm()
            }
        }
        .navigationTitle("Mon serveur")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ServerLoginForm: View {
    @State private var kind = ServerAccount.Kind.navidrome
    @State private var address = ""
    @State private var username = ""
    @State private var password = ""
    @State private var isConnecting = false
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Group {
                Section {
                    Picker("Type de serveur", selection: $kind) {
                        ForEach(ServerAccount.Kind.allCases) { Text(verbatim: $0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    TextField("Adresse du serveur", text: $address, prompt: Text(verbatim: "192.168.1.10:4533"))
                        .keyboardType(.URL)
                        .textContentType(.URL)
                    TextField("Nom d'utilisateur", text: $username).textContentType(.username)
                    SecureField("Mot de passe", text: $password).textContentType(.password)
                } footer: {
                    Text("Navidrome convient aussi aux autres serveurs compatibles Subsonic. Melo garde un jeton de connexion dans le trousseau de l'iPhone, jamais ton mot de passe.")
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                Section {
                    Button { connect() } label: {
                        HStack {
                            Text("Se connecter")
                            Spacer()
                            if isConnecting { ProgressView() }
                        }
                    }
                    .disabled(isConnecting || address.isEmpty || username.isEmpty)
                } footer: {
                    if let errorMessage { Text(errorMessage).foregroundStyle(.orange) }
                }
            }
            .listRowBackground(Palette.surface)
        }
        .scrollContentBackground(.hidden)
        .background { ThemeBackground() }
    }

    private func connect() {
        isConnecting = true
        errorMessage = nil
        Task {
            defer { isConnecting = false }
            do {
                try await ServerStore.shared.connect(kind: kind, address: address, username: username, password: password)
            } catch {
                errorMessage = ServerStore.message(for: error)
            }
        }
    }
}

private struct ServerCatalogue: View {
    /// Everything that starts a new search.
    private struct Request: Equatable {
        var query = ""
        var category = SearchCategory.all
        var attempt = 0
    }

    let client: any MusicServerClient
    @Environment(PlayerViewModel.self) private var player
    @State private var albums: [Album] = []
    @State private var playlists: [Playlist] = []
    @State private var isLoaded = false
    @State private var query = ""
    @State private var request = Request()
    @State private var result: SearchResult?
    @State private var isLoadingMore = false
    @State private var errorMessage: String?
    @State private var isConfirmingLogout = false

    private static let categories: [SearchCategory] = [.all, .songs, .albums, .artists, .playlists]

    var body: some View {
        List {
            if !ServerStore.shared.isRemembered {
                Text("La connexion n'a pas pu être enregistrée : il faudra la refaire à la prochaine ouverture.")
                    .font(.footnote).foregroundStyle(Palette.textSecondary).meloRow()
            }
            if !request.query.isEmpty { categoryPicker }
            if let errorMessage {
                StateView(kind: .error(errorMessage, retry: { request.attempt += 1 })).meloRow()
            } else if request.query.isEmpty {
                home
            } else {
                results
            }
        }
        .meloListStyle()
        .searchable(text: $query, prompt: Text("Chercher sur mon serveur"))
        .onSubmit(of: .search) { request.query = query.trimmingCharacters(in: .whitespaces) }
        .onChange(of: query) { _, text in
            if text.isEmpty { request.query = "" }
        }
        .task(id: request) { await load() }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { isConfirmingLogout = true } label: { Image(systemName: "rectangle.portrait.and.arrow.right") }
                    .accessibilityLabel(Text("Se déconnecter"))
            }
        }
        .confirmationDialog("Se déconnecter du serveur ?", isPresented: $isConfirmingLogout, titleVisibility: .visible) {
            Button("Se déconnecter", role: .destructive) { ServerStore.shared.disconnect() }
        } message: {
            Text("Ses titres restent dans tes playlists, mais ne pourront plus être lus.")
        }
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Self.categories) { category in
                    Chip(category.title, isSelected: request.category == category) { request.category = category }
                }
            }
        }
        .meloRow()
    }

    // MARK: - Home

    @ViewBuilder private var home: some View {
        if !isLoaded {
            loading
        } else if albums.isEmpty && playlists.isEmpty {
            Text("Aucune musique trouvée sur ce serveur.").foregroundStyle(Palette.textSecondary).meloRow()
        }
        if !playlists.isEmpty {
            Section {
                ForEach(playlists) { row(.playlist($0)) }
            } header: {
                SectionHeader(title: "Playlists").padding(.horizontal, -16)
            }
        }
        if !albums.isEmpty {
            Section {
                ForEach(albums) { row(.album($0)) }
            } header: {
                SectionHeader(title: "Ajoutés récemment").padding(.horizontal, -16)
            }
        }
    }

    private var loading: some View {
        ProgressView().frame(maxWidth: .infinity).padding().meloRow()
    }

    // MARK: - Results

    @ViewBuilder private var results: some View {
        if let result {
            if result.isEmpty { Text("Aucun résultat.").foregroundStyle(Palette.textSecondary).meloRow() }
            ForEach(result.items) { row($0) }
            if result.hasMore {
                Button("Charger plus de résultats") { loadMore(after: result) }
                    .frame(maxWidth: .infinity)
                    .disabled(isLoadingMore)
                    .meloRow()
            }
        } else {
            loading
        }
    }

    @ViewBuilder private func row(_ item: SearchItem) -> some View {
        switch item {
        case .track(let track):
            Button {
                let tracks = result?.tracks ?? [track]
                player.play(tracks, startAt: tracks.firstIndex(of: track) ?? 0)
            } label: {
                TrackRow(track: track)
            }
            .buttonStyle(.plain)
            .trackActions(track)
            .meloRow()
        case .album(let album):
            NavigationLink(value: CollectionDetailViewModel.Kind.album(album)) {
                label(album.title, [album.artistName, album.year ?? ""].filter { !$0.isEmpty }.joined(separator: " · "),
                      album.artworkURL, symbol: "square.stack")
            }
            .meloRow()
        case .playlist(let playlist):
            NavigationLink(value: CollectionDetailViewModel.Kind.playlist(playlist)) {
                label(playlist.title, playlist.trackCount.map { String(localized: "\($0) titres") } ?? "",
                      playlist.artworkURL, symbol: "music.note.list")
            }
            .meloRow()
        case .artist(let artist):
            NavigationLink(value: ArtistRoute(artist)) {
                label(artist.name, String(localized: "Artiste"), artist.artworkURL, symbol: "person.fill", corner: .circle)
            }
            .meloRow()
        }
    }

    private func label(_ title: String, _ subtitle: String, _ artwork: URL?, symbol: String,
                       corner: ArtworkCornerStyle? = nil) -> some View {
        HStack(spacing: 12) {
            ArtworkView(url: artwork, size: 52, cornerStyle: corner, placeholderSymbol: symbol)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.body.weight(.medium))
                if !subtitle.isEmpty {
                    Text(subtitle).font(.melo(.caption)).foregroundStyle(Palette.textSecondary)
                }
            }
            .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Loading

    private func load() async {
        errorMessage = nil
        do {
            if request.query.isEmpty {
                result = nil
                guard !isLoaded else { return }
                async let newest = client.newestAlbums()
                async let lists = client.playlists()
                (albums, playlists) = try await (newest, lists)
                isLoaded = true
            } else {
                result = nil
                let page = try await client.search(request.query, category: request.category)
                if !Task.isCancelled { result = page }
            }
        } catch {
            if !Task.isCancelled { errorMessage = MusicSourceError.from(error).errorDescription ?? "" }
        }
    }

    private func loadMore(after previous: SearchResult) {
        isLoadingMore = true
        Task {
            defer { isLoadingMore = false }
            guard let page = try? await client.loadMore(after: previous),
                  result?.query == previous.query, result?.category == previous.category else { return }
            let known = Set(previous.items.map(\.id))
            result?.items += page.items.filter { !known.contains($0.id) }
            result?.continuation = page.continuation
        }
    }
}

#Preview {
    NavigationStack { ServerView() }.meloEnvironment(AppEnvironment.preview())
}
