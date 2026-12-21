import Foundation
import Testing
@testable import Melo

/// Offline tests of the fast resolver's parsing (InnerTube player JSON + HLS master playlist).
struct InnerTubeStreamResolverTests {
    private func json(_ object: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: object)
    }

    @Test func parsesHLSURLAndExpiry() throws {
 let data = try json([
     "playabilityStatus": ["status": "OK"],
     "streamingData": ["expiresInSeconds": "21540",
         "hlsManifestUrl": "https://manifest.googlevideo.com/api/manifest/hls_variant/id/abc/file/index.m3u8"],
 ])
        let response = try InnerTubeStreamResolver.parsePlayerResponse(data)
        #expect(response.hlsManifestURL.host == "manifest.googlevideo.com")
 #expect(response.expiresIn == 21540)
    }

    @Test(arguments: [
        ("LOGIN_REQUIRED", "Sign in to confirm you're not a bot", MusicSourceError.streamUnavailable(.extractionFailed)),
        ("LOGIN_REQUIRED", "Sign in to confirm your age", MusicSourceError.streamUnavailable(.ageRestricted)),
 ("UNPLAYABLE", "", MusicSourceError.streamUnavailable(.regionBlocked)),
        ("ERROR", "Video unavailable", MusicSourceError.streamUnavailable(.unavailable)),
    ])
    func mapsPlayabilityErrors(status: String, reason: String, expected: MusicSourceError) throws {
        let data = try json(["playabilityStatus": ["status": status, "reason": reason]])
 #expect(throws: expected) { try InnerTubeStreamResolver.parsePlayerResponse(data) }
    }

    @Test func missingHLSIsNoCompatibleFormat() throws {
 let data = try json(["playabilityStatus": ["status": "OK"], "streamingData": ["adaptiveFormats": []]])
        #expect(throws: MusicSourceError.streamUnavailable(.noCompatibleFormat)) {
     try InnerTubeStreamResolver.parsePlayerResponse(data)
 }
    }

    @Test func garbageIsDecodingError() {
 #expect(throws: MusicSourceError.decoding) {
     try InnerTubeStreamResolver.parsePlayerResponse(Data("<html>".utf8))
        }
    }

    /// Shape copied from a real VISIONOS master (Dec. 2026), URIs shortened.
    static let master = """
    #EXTM3U
    #EXT-X-INDEPENDENT-SEGMENTS
    #EXT-X-MEDIA:URI="https://rr4.googlevideo.com/api/manifest/hls_playlist/itag/233/index.m3u8",TYPE=AUDIO,GROUP-ID="233",NAME="Default",YT-EXT-ABSOLUTE-LOUDNESS=-12.960,DEFAULT=YES,AUTOSELECT=YES
    #EXT-X-MEDIA:URI="https://rr4.googlevideo.com/api/manifest/hls_playlist/itag/234/index.m3u8",TYPE=AUDIO,GROUP-ID="234",NAME="Default",YT-EXT-ABSOLUTE-LOUDNESS=-12.960,DEFAULT=YES,AUTOSELECT=YES
    #EXT-X-STREAM-INF:BANDWIDTH=216001,CODECS="avc1.4D400D,mp4a.40.5",RESOLUTION=320x240,FRAME-RATE=25,AUDIO="233",CLOSED-CAPTIONS=NONE
    https://rr4.googlevideo.com/api/manifest/hls_playlist/itag/229/index.m3u8
    #EXT-X-STREAM-INF:BANDWIDTH=300468,CODECS="avc1.4D400D,mp4a.40.2",RESOLUTION=320x240,FRAME-RATE=25,AUDIO="234",CLOSED-CAPTIONS=NONE
    https://rr4.googlevideo.com/api/manifest/hls_playlist/itag/230/index.m3u8
    """

    @Test func prefersAACLCAudioGroup() {
        let url = InnerTubeStreamResolver.bestAudioPlaylist(inMaster: Self.master,
       baseURL: URL(string: "https://manifest.googlevideo.com/x/index.m3u8")!)
        #expect(url?.absoluteString.contains("/itag/234/") == true)
    }

    @Test func fallsBackToFirstAudioGroup() {
        let master = Self.master.replacingOccurrences(of: "mp4a.40.2", with: "mp4a.40.5")
 let url = InnerTubeStreamResolver.bestAudioPlaylist(inMaster: master,
       baseURL: URL(string: "https://manifest.googlevideo.com/x/index.m3u8")!)
 #expect(url?.absoluteString.contains("/itag/233/") == true)
    }

    @Test func noAudioRenditionReturnsNil() {
 #expect(InnerTubeStreamResolver.bestAudioPlaylist(inMaster: "#EXTM3U\n",
           baseURL: URL(string: "https://a.b/c")!) == nil)
    }

    @Test func attributeParsing() {
        let line = #"#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="234",NAME="Default""#
        #expect(InnerTubeStreamResolver.attribute("TYPE", in: line) == "AUDIO")
        #expect(InnerTubeStreamResolver.attribute("GROUP-ID", in: line) == "234")
        #expect(InnerTubeStreamResolver.attribute("ID", in: line) == nil, "must not match inside GROUP-ID")
    }

    @Test func parsesVisitorData() {
 let data = Data(#"{"responseContext":{"visitorData":"Cgt4eHh4","serviceTrackingParams":[]}}"#.utf8)
 #expect(VisitorDataProvider.parseVisitorData(data) == "Cgt4eHh4")
 #expect(VisitorDataProvider.parseVisitorData(Data("{}".utf8)) == nil)
    }
}
