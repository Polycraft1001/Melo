import SwiftData

/// All persisted models. Add new `@Model` types here.
enum MeloSchema {
    static let models: [any PersistentModel.Type] = [
        FavoriteTrack.self,
        StoredPlaylist.self,
        PlaylistEntry.self,
 HistoryEntry.self,
    ]

    @MainActor
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory)
 return try ModelContainer(for: Schema(models), configurations: configuration)
    }
}
