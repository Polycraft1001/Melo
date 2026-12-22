import Foundation

/// Errors exposed by a `MusicSourceService`, already translated for the UI.
enum MusicSourceError: Error, Equatable, Sendable {
    case noConnection
    case timeout
    case rateLimited
    case httpStatus(Int)
    /// The response format changed: the source probably needs an update.
    case decoding
    case notFound
    case streamUnavailable(StreamUnavailableReason)
    /// InnerTube refused our client name/version: Melo needs an update of `clientVersion`.
    case clientRejected(String)
    case unknown(String)

    enum StreamUnavailableReason: Equatable, Sendable {
        case ageRestricted
        case regionBlocked
        case privateVideo
        case membersOnly
 case liveStream
        case noCompatibleFormat
        case extractionFailed
        case unavailable
    }

    /// Whether retrying the same request later may succeed.
    var isRetryable: Bool {
        switch self {
 case .noConnection, .timeout, .rateLimited, .unknown: true
        case .httpStatus(let code): code >= 500
        case .streamUnavailable(let reason): reason == .extractionFailed
        case .decoding, .notFound, .clientRejected: false
        }
    }

    /// Converts any error (URLError, decoding error…) into a `MusicSourceError`.
    static func from(_ error: any Error) -> MusicSourceError {
 if let error = error as? MusicSourceError { return error }
        if let urlError = error as? URLError {
     switch urlError.code {
     case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed,
   .internationalRoamingOff, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
         return .noConnection
     case .timedOut:
  return .timeout
     default:
         return .unknown(urlError.localizedDescription)
     }
 }
        if error is DecodingError { return .decoding }
        return .unknown(String(describing: error))
    }
}

extension MusicSourceError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .noConnection:
     String(localized: "Pas de connexion Internet.")
 case .timeout:
     String(localized: "Le serveur met trop de temps à répondre.")
        case .rateLimited:
     String(localized: "Trop de requêtes. Réessaie dans quelques instants.")
        case .httpStatus(let code):
     String(localized: "Le service a répondu avec une erreur (\(code)).")
        case .decoding:
     String(localized: "La réponse du service n'a pas pu être lue. Une mise à jour de Melo est peut-être nécessaire.")
        case .notFound:
     String(localized: "Contenu introuvable.")
 case .clientRejected:
     String(localized: "YouTube Music refuse la version du client utilisée par Melo. Mets Melo à jour (nouvelle version dans SideStore) ; la lecture des titres en cache peut encore marcher.")
 case .streamUnavailable(let reason):
     reason.message
        case .unknown:
     String(localized: "Une erreur inattendue est survenue.")
        }
    }
}

extension MusicSourceError.StreamUnavailableReason {
    var message: String {
 switch self {
        case .ageRestricted: String(localized: "Ce titre est soumis à une limite d'âge et ne peut pas être lu.")
 case .regionBlocked: String(localized: "Ce titre n'est pas disponible dans ton pays.")
 case .privateVideo: String(localized: "Ce titre est privé.")
        case .membersOnly: String(localized: "Ce titre est réservé aux membres de la chaîne.")
        case .liveStream: String(localized: "Les diffusions en direct ne sont pas prises en charge.")
        case .noCompatibleFormat: String(localized: "Aucun format audio compatible n'est disponible pour ce titre.")
        case .extractionFailed: String(localized: "Impossible de récupérer le flux audio pour le moment.")
 case .unavailable: String(localized: "Ce titre n'est pas disponible.")
        }
    }
}

extension MusicSourceError {
    /// Reads an InnerTube error body (`{"error":{"code":400,"message":…,"status":…}}`) and tells
    /// whether it is a refusal of the client itself (outdated or unknown `clientVersion`).
    static func innerTubeRejection(status: Int, body: Data) -> MusicSourceError? {
        guard [400, 403].contains(status),
let root = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
let error = root["error"] as? [String: Any] else { return nil }
        let message = (error["message"] as? String) ?? ""
        let state = (error["status"] as? String) ?? ""
        let text = (message + " " + state).lowercased()
        let mentionsClient = text.contains("client") || text.contains("version")
 let isPrecondition = state == "FAILED_PRECONDITION" || text.contains("precondition check failed")
        guard mentionsClient || isPrecondition else { return nil }
        return .clientRejected(message.isEmpty ? state : message)
    }
}
