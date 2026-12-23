import PhotosUI
import SwiftUI
import UIKit

/// Cover chosen by the user, or the mosaic of the tracks.
struct PlaylistCover: View {
    let playlist: StoredPlaylist
    var size: CGFloat
    @Environment(AppearanceSettings.self) private var appearance

    var body: some View {
        if let data = playlist.coverData, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(appearance.artworkCorners.shape(for: size))
                .accessibilityHidden(true)
        } else {
            PlaylistMosaicView(urls: playlist.artworkURLs, size: size)
        }
    }
}

/// Name, description and cover of a playlist.
struct PlaylistEditSheet: View {
    let playlist: StoredPlaylist
    @Environment(LibraryRepository.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var details: String
    @State private var coverData: Data?
    @State private var pickedItem: PhotosPickerItem?
    @State private var pickingFailed = false

    init(playlist: StoredPlaylist) {
        self.playlist = playlist
        _name = State(initialValue: playlist.name)
        _details = State(initialValue: playlist.details ?? "")
        _coverData = State(initialValue: playlist.coverData)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Image") {
                    if let coverData, let image = UIImage(data: coverData) {
                        Image(uiImage: image).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 180)
                    }
                    PhotosPicker("Choisir une image", selection: $pickedItem, matching: .images)
                    if coverData != nil {
                        Button("Retirer l'image", role: .destructive) { coverData = nil; pickedItem = nil }
                    }
                    if pickingFailed {
                        Text("Cette image n'a pas pu être lue.").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section("Nom") { TextField("Nom", text: $name) }
                Section("Description") { TextField("Description", text: $details, axis: .vertical).lineLimit(3...8) }
            }
            .navigationTitle("Modifier la playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        library.renamePlaylist(playlist, to: name)
                        library.setDetails(details, coverData: coverData, of: playlist)
                        dismiss()
                    }
                }
            }
            .task(id: pickedItem) { await loadPickedImage() }
        }
    }

    private func loadPickedImage() async {
        guard let pickedItem else { return }
        let data = try? await pickedItem.loadTransferable(type: Data.self)
        guard !Task.isCancelled else { return }
        let cover = data.flatMap { UIImage(data: $0) }.flatMap { Self.squareJPEG($0) }
        pickingFailed = cover == nil
        if let cover { coverData = cover }
    }

    /// Square and small: the cover is also part of the backups.
    static func squareJPEG(_ image: UIImage, side: CGFloat = 600) -> Data? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let scale = max(side / image.size.width, side / image.size.height)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
            .jpegData(withCompressionQuality: 0.8) { _ in
                image.draw(in: CGRect(x: (side - size.width) / 2, y: (side - size.height) / 2,
                                      width: size.width, height: size.height))
            }
    }
}
