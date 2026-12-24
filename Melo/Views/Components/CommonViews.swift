import SwiftUI

/// Pressable style with a subtle scale, used by artwork cards and player controls.
struct PressableButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.96

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

/// Section header: title in the theme typeface, with an optional action on the trailing edge.
struct SectionHeader: View {
    let title: LocalizedStringKey
    var action: (label: LocalizedStringKey, perform: () -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .meloHeading(.title3)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            if let action {
                Button(action: action.perform) {
                    Text(action.label).font(.melo(.subheadline, weight: .semibold))
                }
                .foregroundStyle(Palette.accent)
            }
        }
        .padding(.horizontal, 16)
    }
}

/// Artwork card with 2 lines, for horizontal shelves.
struct ArtworkCard: View {
    let title: String
    let subtitle: String
    let artworkURL: URL?
    var mosaic: [URL]?
    var size: CGFloat = 148
    var circular = false

    var body: some View {
        VStack(alignment: circular ? .center : .leading, spacing: 8) {
            if let mosaic {
                PlaylistMosaicView(urls: mosaic, size: size)
            } else {
                ArtworkView(url: artworkURL, size: size, cornerStyle: circular ? .circle : nil)
            }
            VStack(alignment: circular ? .center : .leading, spacing: 2) {
                Text(title)
                    .font(.melo(.subheadline, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.melo(.caption))
                    .foregroundStyle(Palette.textSecondary)
            }
            .lineLimit(1)
        }
        .frame(width: size, alignment: circular ? .center : .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Play/pause button in the shape of the theme.
struct BigPlayButton: View {
    let isPlaying: Bool
    var size: CGFloat = 56
    let action: () -> Void

    var body: some View {
        let look = Theme.skin
        Button(action: action) {
            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: size * 0.38, weight: .bold))
                .foregroundStyle(Palette.onAccent)
                .frame(width: size, height: size)
                .background(look.playShape.fill(Palette.accentDeep))
                .overlay {
                    if look.outlinesPlayButton {
                        look.playShape.strokeBorder(Palette.borderSoft, lineWidth: look.outlineWidth)
                    }
                }
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(isPlaying ? Text("Pause") : Text("Lecture"))
    }
}

/// Primary (filled) or secondary action button.
struct MeloButtonStyle: ButtonStyle {
    var primary = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.melo(.body, weight: .bold))
            .foregroundStyle(primary ? Palette.onAccent : Color.primary)
            .padding(.horizontal, 20)
            .frame(minHeight: 48)
            .meloControl(fill: primary ? Palette.accentDeep : Palette.elevated)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// Filter chip (search categories, library filters).
struct Chip: View {
    let title: Text
    let isSelected: Bool
    let action: () -> Void

    init(_ title: LocalizedStringKey, isSelected: Bool, action: @escaping () -> Void) {
        self.init(text: Text(title), isSelected: isSelected, action: action)
    }

    init(_ title: LocalizedStringResource, isSelected: Bool, action: @escaping () -> Void) {
        self.init(text: Text(title), isSelected: isSelected, action: action)
    }

    init(text: Text, isSelected: Bool, action: @escaping () -> Void) {
        self.title = text
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            title
                .font(.melo(.subheadline, weight: .semibold))
                .foregroundStyle(isSelected ? Palette.onAccent : Color.primary)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .meloControl(fill: isSelected ? Palette.accentDeep : Palette.elevated)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension View {
    /// Background of buttons and chips. Themes drawn with lines also get an outline.
    func meloControl(fill: Color) -> some View {
        let look = Theme.skin
        let shape = look.controlShape
        return background(shape.fill(fill))
            .overlay { if look.outlinesControls { shape.strokeBorder(Palette.borderSoft, lineWidth: look.outlineWidth) } }
            .contentShape(shape)
    }

    /// Light haptic, honoring the user's setting.
    func meloHaptic<T: Equatable>(_ trigger: T, enabled: Bool) -> some View {
        sensoryFeedback(.impact(weight: .light), trigger: trigger) { _, _ in enabled }
    }
}
