import Foundation
import YouTubeKit

/// Turns a YouTube video id into a playable audio URL, using YouTubeKit.
///
/// Only `.local` extraction is used: YouTubeKit's remote fallback would send the
/// video ids to a third-party server.
///
/// Startup speed (see docs/DEVELOPPEMENT.md, "Performance"):
/// - The first extraction downloads and parses YouTube's player JS; YouTubeKit caches it
///   statically, so `warmUp()` runs one throwaway extraction at launch.
/// - YouTubeKit's `availableAt` follows the length of the pre-roll ad (often 5-30 s).
///   Waiting for it was the main cause of slow starts, so by default the URL is returned
///   immediately. If YouTube answers 403, `YouTubeMusicSource` resolves again with
///   `honorAvailability: true` (wait included).
struct StreamResolver: Sendable {

    /// Short, always-available video used to warm the JS cache.
    static let warmUpVideoID = "jNQXAC9IVRw"

    func resolve(trackID: String, honorAvailability: Bool = false) async throws -> StreamInfo {
        let youtube = YouTube(videoID: trackID, methods: [.local])

        let streams: [YouTubeKit.Stream]
        do {
     streams = try await youtube.streams
        } catch {
     throw Self.map(error)
        }

        guard let stream = Self.bestPlayableStream(in: streams) else {
     throw MusicSourceError.streamUnavailable(.noCompatibleFormat)
        }

 if honorAvailability {
     try await stream.waitUntilAvailable()
 }

        return StreamInfo(trackID: trackID,
            url: stream.url,
     mimeType: stream.fileExtension == .m4a ? "audio/mp4" : nil,
            bitrate: stream.averageBitrate ?? stream.bitrate)
    }

    /// Fills YouTubeKit's static JS cache so the first real track starts faster.
    func warmUp() async {
        _ = try? await YouTube(videoID: Self.warmUpVideoID, methods: [.local]).streams
    }

    /// AVPlayer cannot play Opus/WebM: prefer AAC (m4a) audio-only streams,
    /// then any natively playable audio-only stream, then a small muxed video as a last resort.
    static func bestPlayableStream(in streams: [YouTubeKit.Stream]) -> YouTubeKit.Stream? {
        let audioOnly = streams.filterAudioOnly().filter(\.isNativelyPlayable)
 if let aac = audioOnly.filter({ $0.fileExtension == .m4a }).highestAudioBitrateStream() {
            return aac
        }
        if let audio = audioOnly.highestAudioBitrateStream() {
     return audio
 }
        return streams.filterVideoAndAudio().filter(\.isNativelyPlayable).lowestResolutionStream()
    }

    private static func map(_ error: any Error) -> MusicSourceError {
        guard let error = error as? YouTubeKitError else {
     let mapped = MusicSourceError.from(error)
     if case .unknown = mapped { return .streamUnavailable(.extractionFailed) }
     return mapped
        }
 switch error {
        case .videoAgeRestricted: return .streamUnavailable(.ageRestricted)
        case .videoRegionBlocked: return .streamUnavailable(.regionBlocked)
        case .videoPrivate: return .streamUnavailable(.privateVideo)
        case .membersOnly: return .streamUnavailable(.membersOnly)
 case .liveStreamError: return .streamUnavailable(.liveStream)
        case .videoUnavailable, .recordingUnavailable: return .streamUnavailable(.unavailable)
 default: return .streamUnavailable(.extractionFailed)
 }
    }
}
