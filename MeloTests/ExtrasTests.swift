import AVFoundation
import SwiftUI
import Testing
import UIKit
@testable import Melo

struct BlindTestTests {
    @Test func questionsHaveFourDifferentChoices() {
        var generator = SystemRandomNumberGenerator()
        let tracks = (0..<12).map { Track(id: "t\($0)", title: "Titre \($0)", artistName: "A") }
        let questions = BlindTest.questions(from: tracks + tracks, using: &generator)
        #expect(questions.count == BlindTest.questionCount)
        #expect(Set(questions.map(\.answer.id)).count == questions.count)
        for question in questions {
            #expect(Set(question.choices.map(\.title)).count == BlindTest.choiceCount)
            #expect(question.choices.contains(question.answer))
        }
    }

    @Test func sameTitlesAreNotEnough() {
        var generator = SystemRandomNumberGenerator()
        let tracks = ["Été", "ete", "Nuit", "Jour"].enumerated().map { Track(id: "\($0)", title: $1, artistName: "") }
        #expect(BlindTest.questions(from: tracks, using: &generator).isEmpty)
    }

    @Test func extractStaysInTheTrack() {
        #expect(BlindTest.extractStart(duration: 200, length: 15) == 60)
        #expect(BlindTest.extractStart(duration: 22, length: 15) == 2)
        #expect(BlindTest.extractStart(duration: 10, length: 15) == 0)
        #expect(BlindTest.extractStart(duration: nil, length: 15) == 0)
    }
}

struct ScrobblingTests {
    @Test func halfOfTheTrackIsNeeded() {
        var progress = ListeningProgress(itemID: UUID())
        let start = Date(timeIntervalSince1970: 1_000)
        for step in 0...198 { progress.advance(to: Double(step) / 2, now: start) }
        #expect(progress.takeCompletion(duration: 200) == nil)
        for step in 199...201 { progress.advance(to: Double(step) / 2, now: start) }
        #expect(progress.takeCompletion(duration: 200) == start)
        // Only once.
        #expect(progress.takeCompletion(duration: 200) == nil)
    }

    @Test func seekingIsNotListening() {
        var progress = ListeningProgress(itemID: UUID())
        progress.advance(to: 0)
        progress.advance(to: 190)
        #expect(progress.seconds == 0 && progress.takeCompletion(duration: 200) == nil)
    }

    @Test func bodyFollowsTheDocumentation() throws {
        var track = PreviewData.track
        track.albumTitle = nil
        let listen = try #require(PendingListen(track: track, startedAt: Date(timeIntervalSince1970: 1_700_000_000)))
        let body = try ListenBrainzClient.body(for: [listen])
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["listen_type"] as? String == "single")
        let payload = try #require((json["payload"] as? [[String: Any]])?.first)
        #expect(payload["listened_at"] as? Int == 1_700_000_000)
        let metadata = try #require(payload["track_metadata"] as? [String: Any])
        #expect(metadata["track_name"] as? String == track.title)
        #expect(metadata["release_name"] == nil)
        #expect(PendingListen(track: Track(id: "radio.a", title: "R", artistName: "A"), startedAt: .now) == nil)
    }
}

struct EqualizerTests {
    /// Level of a sine wave after the filters, compared with the original.
    private func change(at frequency: Double, gains: [Double]) -> Double {
        let bus = EqualizerBus()
        bus.send(EqualizerSetup(isEnabled: true, gains: gains))
        let processor = EqualizerProcessor(bus: bus)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44_100)!
        buffer.frameLength = 44_100
        let samples = buffer.floatChannelData![0]
        for index in 0..<44_100 { samples[index] = Float(0.25 * sin(2 * .pi * frequency * Double(index) / 44_100)) }
        processor.prepare(format.streamDescription.pointee)
        processor.process(UnsafeMutableAudioBufferListPointer(buffer.mutableAudioBufferList), frames: 44_100)
        // The filters need a moment to settle.
        let peak = (22_050..<44_100).map { abs(samples[$0]) }.max() ?? 0
        return 20 * log10(Double(peak) / 0.25)
    }

    @Test func bandsChangeOnlyTheirFrequency() {
        // The boost is compensated by the general level, to avoid saturation.
        #expect(abs(change(at: 910, gains: [0, 0, 6, 0, 0])) < 0.3)
        #expect(abs(change(at: 60, gains: [0, 0, 6, 0, 0]) + 6) < 0.3)
        #expect(abs(change(at: 910, gains: [0, 0, -6, 0, 0]) + 6) < 0.3)
        #expect(abs(change(at: 910, gains: [0, 0, 0, 0, 0])) < 0.01)
    }

    @Test func savedValuesAreChecked() {
        #expect(EqualizerSetup(isEnabled: true, gains: [50, .nan]).sanitized().gains == [12, 0, 0, 0, 0])
        for preset in EqualizerPreset.allCases { #expect(preset.gains.count == EqualizerSetup.frequencies.count) }
    }

    @Test func tapIsCreated() { #expect(Equalizer.makeTap() != nil) }
}

struct ThemeGalleryTests {
    /// The folder of the repository: readable from the simulator, which runs on the same Mac.
    @Test func everyThemeOfTheFolderIsReadable() throws {
        let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appending(path: "themes")
        // Missing on a real iPhone.
        guard let index = try? Data(contentsOf: folder.appending(path: "index.json")) else { return }
        let entries = try ThemeGallery.entries(from: index)
        #expect(!entries.isEmpty)
        for entry in entries {
            let theme = try ThemeGallery.theme(from: Data(contentsOf: folder.appending(path: entry.file)))
            #expect(!theme.name.isEmpty && !entry.author.isEmpty)
        }
    }

    @Test func fileNamesStayInTheFolder() {
        for name in ["../a.json", "a/b.json", "index.json", "a.txt", "https://x.fr/a.json"] {
            #expect(!ThemeGallery.Entry(file: name, author: "x").isSafe)
        }
        #expect(ThemeGallery.Entry(file: "mon-theme-2.json", author: "x").isSafe)
    }
}

@MainActor
struct ExtraScreensTests {
    @Test func newScreensRender() async {
        let environment = AppEnvironment.preview()
        let screens: [AnyView] = [
            AnyView(LiveRadioView()),
            AnyView(NavigationStack { YearReviewView() }),
            AnyView(NavigationStack { BlindTestView() }),
            AnyView(NavigationStack { BlindTestGameView(tracks: PreviewData.tracks) }),
            AnyView(NavigationStack { ThemeGalleryView() }),
            AnyView(NavigationStack { EqualizerView() }),
            AnyView(NavigationStack { ListenBrainzView() }),
        ]
        for screen in screens {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            window.rootViewController = UIHostingController(rootView: screen.meloEnvironment(environment))
            window.makeKeyAndVisible()
            try? await Task.sleep(for: .milliseconds(400))
            #expect(window.rootViewController?.view != nil)
        }
    }

    @Test func livePlayerRenders() async {
        let environment = AppEnvironment.preview()
        environment.playerViewModel.play([Track(id: "radio.a1", title: "Radio", artistName: "En direct")])
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(rootView: FullPlayerView().meloEnvironment(environment))
        window.makeKeyAndVisible()
        try? await Task.sleep(for: .milliseconds(400))
        #expect(environment.player.isLive)
        environment.player.stop()
    }

    @Test func extraTextsAreTranslated() throws {
        let path = try #require(Bundle.main.path(forResource: "en", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        #expect(bundle.localizedString(forKey: "En direct", value: nil, table: "Extras") == "Live")
    }
}
