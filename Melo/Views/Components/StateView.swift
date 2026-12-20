import SwiftUI

/// Empty / error / loading placeholders with consistent styling.
struct StateView: View {
    enum Kind {
 case empty(symbol: String, title: LocalizedStringKey, message: LocalizedStringKey? = nil)
        case error(String, retry: (() -> Void)?)
        case loading(LocalizedStringKey? = nil)
    }

    let kind: Kind

    var body: some View {
 Group {
     switch kind {
     case .empty(let symbol, let title, let message):
  ContentUnavailableView {
      Label(title, systemImage: symbol)
  } description: {
      if let message { Text(message) }
  }
     case .error(let message, let retry):
  ContentUnavailableView {
      Label("Oups", systemImage: "wifi.exclamationmark")
  } description: {
      Text(message)
  } actions: {
      if let retry {
   Button("Réessayer", action: retry)
.buttonStyle(.borderedProminent)
      }
  }
     case .loading(let label):
  VStack(spacing: 12) {
      ProgressView().controlSize(.large)
      if let label { Text(label).font(.subheadline).foregroundStyle(.secondary) }
  }
  .frame(maxWidth: .infinity, maxHeight: .infinity)
  .accessibilityElement(children: .combine)
  .accessibilityLabel(Text("Chargement"))
     }
 }
    }
}

#Preview {
    VStack {
        StateView(kind: .empty(symbol: "heart", title: "Aucun favori", message: "Appuie sur ♥ pour en ajouter."))
        StateView(kind: .error("Pas de connexion Internet.", retry: {}))
    }
}
