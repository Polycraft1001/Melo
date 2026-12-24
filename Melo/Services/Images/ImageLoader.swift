import UIKit

/// Loads and caches remote images (artwork).
///
/// - Memory: `NSCache` of decoded, downsampled images (evicted automatically on memory pressure).
/// - Disk: a dedicated `URLCache` (HTTP caching rules of the CDN).
/// - Concurrent requests for the same URL share one download.
actor ImageLoader {
    static let shared = ImageLoader()

    /// `NSCache` is thread-safe, so it can be read synchronously from any thread.
    nonisolated(unsafe) private let memory = NSCache<NSURL, UIImage>()
    private let session: URLSession
    private var inFlight: [URL: Task<UIImage, any Error>] = [:]

    init() {
        memory.countLimit = 300
        memory.totalCostLimit = 80 * 1024 * 1024
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(memoryCapacity: 0, diskCapacity: 200 * 1024 * 1024,
                                          directory: URL.cachesDirectory.appending(path: "Artwork"))
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        session = URLSession(configuration: configuration)
    }

    /// Synchronous memory lookup, used to display an already loaded image without flicker.
    nonisolated func cachedImage(for url: URL) -> UIImage? {
        memory.object(forKey: url as NSURL)
    }

    func image(for url: URL) async throws -> UIImage {
        if let cached = memory.object(forKey: url as NSURL) { return cached }
        if let running = inFlight[url] { return try await running.value }
        // Covers of the user's server: the real address is only known here.
        guard let address = ServerArtwork.resolve(url) else { throw URLError(.badURL) }

        let session = session
        let task = Task.detached(priority: .userInitiated) { () throws -> UIImage in
            let (data, response) = try await session.data(from: address)
            guard (response as? HTTPURLResponse).map({ 200..<300 ~= $0.statusCode }) ?? true,
                  let image = UIImage(data: data) else { throw URLError(.cannotDecodeContentData) }
            // Decode off the main thread so scrolling stays smooth.
            return await image.byPreparingForDisplay() ?? image
        }
        inFlight[url] = task
        defer { inFlight[url] = nil }

        let image = try await task.value
        let cost = Int(image.size.width * image.size.height * image.scale * image.scale * 4)
        memory.setObject(image, forKey: url as NSURL, cost: cost)
        return image
    }

    func clearMemory() {
        memory.removeAllObjects()
    }

    /// Memory and disk.
    func clearAll() {
        clearMemory()
        session.configuration.urlCache?.removeAllCachedResponses()
    }
}
