import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Melo

struct MusicServerTests {
    private let subsonic = ServerAccount(kind: .navidrome, baseURL: URL(string: "https://exemple.fr/musique")!,
                                         username: "lea+test", secret: "jeton-secret", salt: "sel")
    private let jellyfin = ServerAccount(kind: .jellyfin, baseURL: URL(string: "http://192.168.1.10:8096")!,
                                         username: "lea", secret: "jeton-secret", userID: "u1", deviceID: "d1")

    private func query(_ url: URL) -> [String: String] {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return Dictionary(items.map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { $1 })
    }

    @Test func addressesGetTheRightScheme() {
        #expect(ServerAddress.normalize(" 192.168.1.10:4533/ ")?.absoluteString == "http://192.168.1.10:4533")
        #expect(ServerAddress.normalize("nas.local:4533")?.absoluteString == "http://nas.local:4533")
        #expect(ServerAddress.normalize("musique.exemple.fr")?.absoluteString == "https://musique.exemple.fr")
        #expect(ServerAddress.normalize("http://exemple.fr/m/")?.absoluteString == "http://exemple.fr/m")
        #expect(ServerAddress.normalize("  ") == nil)
    }

    /// Example of the Subsonic documentation.
    @Test func subsonicTokenFollowsTheDocumentation() {
        #expect(SubsonicClient.token(password: "sesame", salt: "c19b2d") == "26719a1196d2a940705a59634eb18eab")
    }

    @Test func subsonicStreamsConvertOnlyWhatIOSCannotRead() {
        let client = SubsonicClient(account: subsonic)
        let flac = client.streamURL(id: "1", format: "FLAC")
        #expect(flac.path() == "/musique/rest/stream.view")
        #expect(query(flac)["format"] == "raw")
        #expect(query(client.streamURL(id: "1", format: "opus"))["format"] == "mp3")
        // Not read as a space by the server.
        #expect(flac.absoluteString.contains("u=lea%2Btest"))
    }

    @Test func subsonicAnswersAreRead() throws {
        let json = #"""
        {"subsonic-response":{"status":"ok","version":"1.16.1","album":{"id":"al1","name":"Horizons","artist":"Léa",
        "artistId":"ar1","year":2025,"coverArt":"al-1","song":[{"id":"s1","title":"Nuit","artist":"Léa","artistId":"ar1",
        "album":"Horizons","albumId":"al1","duration":214,"coverArt":"mf-1","suffix":"flac"}]}}}
        """#
        let album = try #require(try SubsonicClient.decode(Data(json.utf8)).album).model
        #expect(album.id == "server.al1" && album.year == "2025")
        let track = try #require(album.tracks?.first)
        #expect(track.id == "server.s1" && track.artistID == "server.ar1" && track.duration == 214)
        #expect(track.isOnServer && track.shareURL == nil && !track.isDownloadable)
    }

    @Test func subsonicErrorsAreMapped() {
        func failure(_ code: Int) -> Data {
            Data(#"{"subsonic-response":{"status":"failed","error":{"code":\#(code),"message":"x"}}}"#.utf8)
        }
        #expect(throws: MusicSourceError.httpStatus(401)) { try SubsonicClient.decode(failure(40)) }
        #expect(throws: MusicSourceError.notFound) { try SubsonicClient.decode(failure(70)) }
        #expect(throws: MusicSourceError.decoding) { try SubsonicClient.decode(Data("<html>".utf8)) }
    }

    @Test func jellyfinAnswersAreRead() throws {
        let json = #"""
        {"Items":[{"Id":"s1","Name":"Nuit","Type":"Audio","RunTimeTicks":2140000000,"Artists":["Léa","Nao"],
        "ArtistItems":[{"Id":"ar1","Name":"Léa"}],"Album":"Horizons","AlbumId":"al1","AlbumPrimaryImageTag":"t",
        "ImageTags":{}}],"TotalRecordCount":1}
        """#
        let items = try JSONDecoder().decode(JellyfinClient.Items.self, from: Data(json.utf8))
        let track = try #require(items.items.first).track
        #expect(track.id == "server.s1" && track.artistName == "Léa, Nao" && track.duration == 214)
        #expect(track.artistID == "server.ar1" && track.albumID == "server.al1")
        #expect(track.artworkURL == ServerArtwork.url(for: "al1"))
    }

    /// Tracks are written in the history and the backups.
    @Test func coversNeverContainTheCredentials() throws {
        let stored = try #require(ServerArtwork.url(for: "al-1"))
        #expect(!stored.absoluteString.contains("secret"))
        for account in [subsonic, jellyfin] {
            let real = try #require(ServerArtwork.resolve(stored, account: account))
            #expect(real.host() == account.baseURL.host())
        }
        #expect(ServerArtwork.resolve(stored, account: nil) == nil)
        let other = URL(string: "https://example.com/a.jpg")!
        #expect(ServerArtwork.resolve(other, account: nil) == other)
    }

    @Test func routerSeparatesTheServerFromYouTube() async throws {
        let source = ServerAwareMusicSource(base: MockMusicSource(), connection: ServerConnection(account: jellyfin))
        let mine = try await source.stream(for: "server.s1", forceRefresh: false)
        #expect(mine.trackID == "server.s1" && mine.url.path() == "/Audio/s1/universal")
        let other = try await source.stream(for: PreviewData.track.id, forceRefresh: false)
        #expect(other.url.host() == "example.com")

        let offline = ServerAwareMusicSource(base: MockMusicSource(), connection: ServerConnection())
        await #expect(throws: MusicSourceError.self) { try await offline.stream(for: "server.s1", forceRefresh: false) }
    }

    @Test func youtubeLinksSkipOtherTracks() {
        let tracks = ["abc", "server.s1", "local-1"].map { Track(id: $0, title: "T", artistName: "") }
        #expect(PlaylistTools.youtubeMusicLinks(tracks).map(\.absoluteString)
            == ["https://www.youtube.com/watch_videos?video_ids=abc"])
    }

    @MainActor @Test func serverScreenRenders() async {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(
            rootView: NavigationStack { ServerView() }.meloEnvironment(AppEnvironment.preview()))
        window.makeKeyAndVisible()
        try? await Task.sleep(for: .milliseconds(400))
        #expect(window.rootViewController?.view != nil)
    }
}

struct LocalizationTests {
    /// The strings are read from the compiled app: also checks that the catalogue is included.
    @Test(arguments: [("Accueil", "Home"), ("Réglages", "Settings"), ("Mon serveur", "My server")])
    func englishIsIncluded(french: String, english: String) throws {
        let path = try #require(Bundle.main.path(forResource: "en", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        #expect(bundle.localizedString(forKey: french, value: nil, table: nil) == english)
    }
}
