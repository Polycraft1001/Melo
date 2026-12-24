import SwiftUI

/// Connection to ListenBrainz with the token of the user's account.
struct ListenBrainzView: View {
    @State private var token = ""
    @State private var isConnecting = false
    @State private var errorMessage: String?
    private let store = ListenBrainzStore.shared

    var body: some View {
        Form {
            Group {
                if let name = store.userName, !store.isTokenRefused {
                    Section {
                        LabeledContent(L("Compte"), value: name)
                        if !store.pending.isEmpty {
                            LabeledContent(L("Écoutes en attente"), value: "\(store.pending.count)")
                            Button(L("Envoyer maintenant")) { store.send() }
                        }
                        Button(L("Se déconnecter"), role: .destructive) { store.disconnect() }
                    } footer: {
                        Text(L("Un titre est envoyé après la moitié de sa durée ou 4 minutes d'écoute. Les radios ne sont pas envoyées."))
                    }
                } else {
                    login
                }
            }
            .listRowBackground(Palette.surface)
        }
        .scrollContentBackground(.hidden)
        .background { ThemeBackground() }
        .navigationTitle(Text(verbatim: "ListenBrainz"))
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private var login: some View {
        Section {
            SecureField(L("Jeton utilisateur"), text: $token)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Link(L("Obtenir mon jeton"), destination: URL(string: "https://listenbrainz.org/settings/")!)
        } footer: {
            Text(L("ListenBrainz garde l'historique de tes écoutes, gratuitement. Le titre, l'artiste et l'heure de chaque écoute lui seront envoyés. Le jeton reste dans le trousseau de l'iPhone."))
        }
        Section {
            Button { connect() } label: {
                HStack {
                    Text(L("Se connecter"))
                    Spacer()
                    if isConnecting { ProgressView() }
                }
            }
            .disabled(isConnecting || token.isEmpty)
        } footer: {
            if let message = errorMessage ?? (store.isTokenRefused ? L("Ce jeton n'est pas valide.") : nil) {
                Text(message).foregroundStyle(.orange)
            }
        }
    }

    private func connect() {
        isConnecting = true
        errorMessage = nil
        Task {
            defer { isConnecting = false }
            do {
                if try await store.connect(token: token) {
                    token = ""
                } else {
                    errorMessage = L("Ce jeton n'est pas valide.")
                }
            } catch {
                errorMessage = MusicSourceError.from(error).errorDescription
            }
        }
    }
}

#Preview {
    NavigationStack { ListenBrainzView() }
}
