import Foundation

extension Array {
    /// Same semantics as SwiftUI's `move(fromOffsets:toOffset:)`, usable without importing SwiftUI.
    mutating func moveElements(fromOffsets source: IndexSet, toOffset destination: Int) {
        let valid = source.filter { indices.contains($0) }
        let moving = valid.map { self[$0] }
        let insertion = destination - valid.filter { $0 < destination }.count
        for index in valid.sorted(by: >) { remove(at: index) }
        insert(contentsOf: moving, at: Swift.min(Swift.max(insertion, 0), count))
    }
}
