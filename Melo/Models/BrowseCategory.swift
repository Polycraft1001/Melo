import Foundation

/// A "browse" tile (genre / mood) that launches a search.
struct BrowseCategory: Identifiable, Hashable, Sendable {
    let title: String
    let query: String
    let symbol: String
    let colorHex: UInt32

    var id: String { query }

    static let all: [BrowseCategory] = [
        BrowseCategory(title: String(localized: "Hits du moment"), query: "hits du moment", symbol: "flame.fill", colorHex: 0xE13300),
 BrowseCategory(title: String(localized: "Rap français"), query: "rap français", symbol: "mic.fill", colorHex: 0x8D67AB),
        BrowseCategory(title: String(localized: "Pop"), query: "pop hits", symbol: "sparkles", colorHex: 0x148A08),
 BrowseCategory(title: String(localized: "Lo-fi"), query: "lofi chill beats", symbol: "moon.stars.fill", colorHex: 0x503750),
 BrowseCategory(title: String(localized: "Électro"), query: "electro", symbol: "waveform", colorHex: 0x0D73EC),
 BrowseCategory(title: String(localized: "Rock"), query: "rock classics", symbol: "guitars.fill", colorHex: 0xE91429),
 BrowseCategory(title: String(localized: "R&B"), query: "rnb hits", symbol: "heart.fill", colorHex: 0xDC148C),
 BrowseCategory(title: String(localized: "Afro"), query: "afrobeats", symbol: "sun.max.fill", colorHex: 0x1E3264),
 BrowseCategory(title: String(localized: "Jazz"), query: "jazz classics", symbol: "music.quarternote.3", colorHex: 0xBA5D07),
        BrowseCategory(title: String(localized: "Chill"), query: "chill vibes", symbol: "leaf.fill", colorHex: 0x477D95),
        BrowseCategory(title: String(localized: "Sport"), query: "workout music", symbol: "figure.run", colorHex: 0x777777),
 BrowseCategory(title: String(localized: "Années 2000"), query: "hits années 2000", symbol: "clock.arrow.circlepath", colorHex: 0xAF2896),
    ]
}
