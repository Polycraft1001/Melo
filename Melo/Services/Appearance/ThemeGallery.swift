import Foundation

/// Themes of the `themes` folder of the GitHub repository.
struct ThemeGallery: Sendable {
    struct Entry: Codable, Equatable, Sendable {
        var file: String
        var author: String

        /// The name comes from the network: it must stay inside the folder.
        var isSafe: Bool {
            file.hasSuffix(".json") && file != "index.json"
                && file.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == ".") }
                && !file.contains("..")
        }
    }

    struct Item: Identifiable, Sendable {
        var author: String
        var theme: CustomTheme
        var id: UUID { theme.id }
    }

    private struct Index: Decodable { var themes: [Entry] }

    static let base = URL(string: "https://raw.githubusercontent.com/Polycraft1001/Melo/main/themes")!
    var http = ServerHTTP()

    static func entries(from data: Data) throws -> [Entry] {
        guard let index = try? JSONDecoder().decode(Index.self, from: data) else { throw MusicSourceError.decoding }
        return index.themes.filter(\.isSafe)
    }

    /// Colors that could not be read are corrected, whoever made the theme.
    static func theme(from data: Data) throws -> CustomTheme {
        var theme = try ThemeSharing.theme(from: data)
        theme.colors = theme.colors.madeReadable()
        return theme
    }

    /// In the order of the index. A theme that cannot be read is skipped.
    func load() async throws -> [Item] {
        let entries = try Self.entries(from: await http.send(request("index.json")))
        return await withTaskGroup(of: (Int, Item?).self) { group in
            for (position, entry) in entries.enumerated() {
                group.addTask {
                    guard let data = try? await http.send(request(entry.file)),
                          let theme = try? Self.theme(from: data) else { return (position, nil) }
                    return (position, Item(author: entry.author, theme: theme))
                }
            }
            var found: [(Int, Item)] = []
            for await (position, item) in group {
                if let item { found.append((position, item)) }
            }
            return found.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }

    private func request(_ file: String) -> URLRequest {
        URLRequest(url: Self.base.appending(path: file), timeoutInterval: 15)
    }
}
