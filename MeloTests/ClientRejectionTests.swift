import Foundation
import Testing
@testable import Melo

/// Task 19: an outdated InnerTube `clientVersion` must give a clear message, not "erreur 400".
struct ClientRejectionTests {
    private func body(_ message: String, status: String) -> Data {
        Data(#"{"error":{"code":400,"message":"\#(message)","status":"\#(status)"}}"#.utf8)
    }

    @Test func preconditionFailureIsAClientRejection() {
        let error = MusicSourceError.innerTubeRejection(status: 400, body: body("Precondition check failed.", status: "FAILED_PRECONDITION"))
        #expect(error == .clientRejected("Precondition check failed."))
    }

    @Test func invalidClientVersionIsAClientRejection() {
        let error = MusicSourceError.innerTubeRejection(status: 400, body: body("Invalid client version", status: "INVALID_ARGUMENT"))
        #expect(error == .clientRejected("Invalid client version"))
    }

    @Test func otherErrorsAreNotRejections() {
 #expect(MusicSourceError.innerTubeRejection(status: 400, body: body("Request contains an invalid argument.", status: "INVALID_ARGUMENT")) == nil)
        #expect(MusicSourceError.innerTubeRejection(status: 500, body: body("Invalid client version", status: "INTERNAL")) == nil)
        #expect(MusicSourceError.innerTubeRejection(status: 400, body: Data("<html>".utf8)) == nil)
    }

    @Test func messageTellsToUpdate() {
 let error = MusicSourceError.clientRejected("x")
        #expect(error.errorDescription?.contains("Mets Melo à jour") == true)
        #expect(!error.isRetryable)
    }
}
