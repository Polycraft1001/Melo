import SwiftUI
import UIKit

/// Picks a few consecutive lines, then shares them as a picture.
struct LyricsShareSheet: View {
    /// Short extract only: the lyrics belong to their authors.
    static let maxLines = 4

    private struct SharedImage: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    let track: Track
    let lines: [String]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var selection: ClosedRange<Int>?
    @State private var sharedImage: SharedImage?

    var body: some View {
        NavigationStack {
            List {
                Text("Choisis jusqu'à \(Self.maxLines) lignes qui se suivent.")
                    .font(.footnote)
                    .foregroundStyle(Palette.textSecondary)
                    .meloRow()
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    let isSelected = selection?.contains(index) ?? false
                    Button { selection = Self.selecting(index, in: selection) } label: {
                        HStack {
                            Text(line).font(.body.weight(isSelected ? .bold : .regular))
                            Spacer(minLength: 8)
                            if isSelected { Image(systemName: "checkmark").foregroundStyle(Palette.accent) }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .meloRow(top: 8, bottom: 8)
                }
            }
            .meloListStyle()
            .navigationTitle("Partager un extrait")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Partager") { share() }.disabled(selection == nil)
                }
            }
            .sheet(item: $sharedImage) { ShareSheet(items: [$0.image]).ignoresSafeArea() }
        }
    }

    /// Extends the selection when the lines stay consecutive and few, otherwise starts a new one.
    static func selecting(_ index: Int, in selection: ClosedRange<Int>?) -> ClosedRange<Int>? {
        guard let selection else { return index...index }
        if selection.contains(index) { return selection.count == 1 ? nil : index...index }
        let extended = min(selection.lowerBound, index)...max(selection.upperBound, index)
        return extended.count <= maxLines ? extended : index...index
    }

    private func share() {
        guard let selection else { return }
        let renderer = ImageRenderer(content: LyricsShareCard(track: track, lines: Array(lines[selection]))
            .environment(\.colorScheme, colorScheme))
        renderer.scale = 3
        sharedImage = renderer.uiImage.map { SharedImage(image: $0) }
    }
}

/// Rendered outside the view tree: it must not read any object from the environment.
private struct LyricsShareCard: View {
    let track: Track
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    Text(line).font(.melo(.title2, weight: .bold)).foregroundStyle(.primary)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title).font(.melo(.headline, weight: .bold)).foregroundStyle(Palette.accent)
                Text(track.artistName).font(.melo(.subheadline)).foregroundStyle(Palette.textSecondary)
            }
            Text("Melo").font(.melo(.caption, weight: .bold)).foregroundStyle(Palette.textSecondary)
        }
        .padding(28)
        .frame(width: 360, alignment: .leading)
        .background(Palette.background)
    }
}
