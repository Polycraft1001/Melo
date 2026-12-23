import Foundation
import Testing
@testable import Melo

@MainActor
struct LocalMusicTests {
    @Test func localTracksPlayFromTheirFile() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "local-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data([0]).write(to: directory.appending(path: "local-1.mp3"))
        let source = LocalAwareMusicSource(base: MockMusicSource(), directory: directory)

        let stream = try await source.stream(for: "local-1", forceRefresh: false)
        #expect(stream.url.lastPathComponent == "local-1.mp3")
        #expect(!stream.isExpired())
        await #expect(throws: MusicSourceError.self) { try await source.stream(for: "local-2", forceRefresh: false) }
        #expect(try await source.stream(for: PreviewData.track.id, forceRefresh: false).trackID == PreviewData.track.id)
    }

    @Test func onlyRemoteTracksHaveALink() {
        #expect(PreviewData.track.shareURL != nil)
        #expect(Track(id: "local-1", title: "A", artistName: "").shareURL == nil)
    }

    @Test func unreadableFilesAreRejected() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).mp3")
        try Data("pas de musique".utf8).write(to: file)
        let store = LocalMusicStore(directory: FileManager.default.temporaryDirectory.appending(path: "local-\(UUID())"))
        #expect(await store.importFiles([file]) == 1)
        #expect(store.tracks.isEmpty)
    }
}

@MainActor
struct AutoThemeTests {
    @Test func nightMayCrossMidnight() {
        #expect(AutoTheme.isNight(hour: 23, dayStart: 7, nightStart: 20))
        #expect(AutoTheme.isNight(hour: 3, dayStart: 7, nightStart: 20))
        #expect(!AutoTheme.isNight(hour: 7, dayStart: 7, nightStart: 20))
        #expect(AutoTheme.isNight(hour: 2, dayStart: 9, nightStart: 1))
        #expect(!AutoTheme.isNight(hour: 0, dayStart: 9, nightStart: 1))
    }

    @Test func manualChoiceStaysUntilTheNextChange() throws {
        let defaults = UserDefaults(suiteName: "melo.test.\(UUID())")!
        let appearance = AppearanceSettings(defaults: defaults)
        defer { appearance.apply(.vinyl) }
        defaults.set(true, forKey: AutoTheme.Key.enabled)
        defaults.set(AppSkin.disco.rawValue, forKey: AutoTheme.Key.nightSkin)
        let calendar = Calendar.current
        let evening = try #require(calendar.date(bySettingHour: 22, minute: 0, second: 0, of: .now))
        let morning = try #require(calendar.date(bySettingHour: 10, minute: 0, second: 0, of: .now))

        AutoTheme.applyIfNeeded(to: appearance, defaults: defaults, now: evening)
        #expect(appearance.skin == .disco)
        appearance.apply(.lofi)
        AutoTheme.applyIfNeeded(to: appearance, defaults: defaults, now: evening)
        #expect(appearance.skin == .lofi)
        AutoTheme.applyIfNeeded(to: appearance, defaults: defaults, now: morning)
        #expect(appearance.skin == .vinyl)
    }
}
