import SwiftUI

/// Look of the synced lyrics, chosen from the player of the theme.
enum LyricsLook: Equatable {
    case plain, giant, neon, paper, glow

    init(_ stage: ThemeStageKind) {
        switch stage {
        case .monument, .drift, .warehouse, .metal: self = .giant
        case .screen, .glitch: self = .neon
        case .poster, .polaroid, .acid, .manga, .jazz, .woodblock: self = .paper
        case .halo, .mirrorBall, .disc, .vapor, .cathedral: self = .glow
        case .cover, .turntable, .cassette: self = .plain
        }
    }

    /// Words already lit in the karaoke look. LRCLIB only gives the time of each line:
    /// the words are spread evenly, this is not a real word by word timing.
    static func litWords(count: Int, progress: Double) -> Int {
        guard count > 0 else { return 0 }
        return min(count, Int(min(max(progress, 0), 1) * Double(count)) + 1)
    }
}

/// Large lyrics: the current line stands out, the others are blurred until the user scrolls.
struct SyncedLyricsList: View {
    let lines: [Lyrics.Line]
    let textScale: Double

    @Environment(PlayerViewModel.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .title2) private var lineSize: CGFloat = 32
    /// The user is reading ahead: no blur, and the list stays where it is.
    @State private var isBrowsing = false
    @State private var browsedAt = Date.distantPast

    private static let browsingTime: TimeInterval = 4
    /// Longest time taken by a line: what follows is probably music.
    private static let longestLine: TimeInterval = 6

    var body: some View {
        // Small lead: the line lights up as it starts, not after.
        let time = player.displayedTime + 0.3
        let current = Lyrics(synced: lines).currentIndex(at: time)
        let look = LyricsLook(Theme.skin.stage)
        GeometryReader { area in
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 26) {
                        ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                            Button {
                                isBrowsing = false
                                player.seek(to: line.time)
                            } label: {
                                LyricsLineView(text: line.text.isEmpty ? "♪" : line.text, look: look,
                                               size: lineSize * textScale,
                                               distance: abs(index - (current ?? 0)),
                                               progress: index == current ? progress(of: index, at: time) : nil,
                                               isBlurred: !isBrowsing)
                            }
                            .buttonStyle(.plain)
                            .id(index)
                        }
                        Text("Paroles synchronisées · LRCLIB")
                            .font(.melo(.caption2)).foregroundStyle(Palette.textSecondary)
                    }
                    .padding(.horizontal, 24)
                    // The first and last lines can also reach the middle.
                    .padding(.vertical, area.size.height * 0.4)
                }
                .modifier(ScrollTouch {
                    browsedAt = .now
                    if !isBrowsing { withAnimation(.easeOut(duration: 0.2)) { isBrowsing = true } }
                })
                .onChange(of: current) { _, index in
                    guard let index, Date.now.timeIntervalSince(browsedAt) > Self.browsingTime else { return }
                    withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.85)) {
                        isBrowsing = false
                        proxy.scrollTo(index, anchor: .center)
                    }
                }
                .onAppear { if let current { proxy.scrollTo(current, anchor: .center) } }
            }
        }
    }

    private func progress(of index: Int, at time: TimeInterval) -> Double {
        let start = lines[index].time
        let end = index + 1 < lines.count ? lines[index + 1].time : start + Self.longestLine
        let length = min(max(end - start, 0.1), Self.longestLine)
        return min(max((time - start) / length, 0), 1)
    }
}

private struct LyricsLineView: View {
    let text: String
    let look: LyricsLook
    let size: CGFloat
    /// Lines between this one and the current one.
    let distance: Int
    /// Only for the current line.
    let progress: Double?
    let isBlurred: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var isCurrent: Bool { progress != nil }

    var body: some View {
        styled
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            // Scaled, not resized: the list does not move when the line changes.
            .scaleEffect(isCurrent ? 1 : 0.84, anchor: .leading)
            .opacity(isCurrent ? 1 : (isBlurred ? max(0.65 - Double(distance) * 0.08, 0.25) : 0.75))
            .blur(radius: isCurrent || !isBlurred ? 0 : min(CGFloat(distance) * 0.9, 4))
            .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.8), value: isCurrent)
            .contentShape(Rectangle())
            .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    @ViewBuilder private var styled: some View {
        switch look {
        case .plain:
            Text(text)
                .font(.system(size: size, weight: .bold, design: Theme.skin.fontDesign))
                .foregroundStyle(isCurrent ? Palette.accent : Color.primary)
        case .giant:
            Text(text.uppercased())
                .font(.system(size: size * 1.9, weight: .black).width(.compressed))
                .lineSpacing(-size * 0.2)
                .foregroundStyle(isCurrent ? Color.primary : Palette.textSecondary)
        case .neon:
            Text(karaoke)
                .font(.system(size: size * 0.9, weight: .bold, design: .monospaced))
                .shadow(color: isCurrent ? Palette.accent.opacity(0.8) : .clear, radius: 9)
        case .paper:
            Text(text)
                .font(.system(size: size, weight: .black).width(.condensed))
                .foregroundStyle(isCurrent ? Palette.onAccent : Color.primary)
                .padding(.horizontal, isCurrent ? 12 : 0)
                .padding(.vertical, 6)
                .background {
                    if isCurrent {
                        Rectangle().fill(Palette.accentDeep)
                            .overlay(Rectangle().strokeBorder(Palette.borderSoft, lineWidth: 2.5))
                            .background { Rectangle().fill(Palette.borderSoft).offset(x: 5, y: 5) }
                    }
                }
                .rotationEffect(.degrees(isCurrent ? -1.5 : 0), anchor: .leading)
        case .glow:
            Text(text)
                .font(.system(size: size, weight: .semibold, design: Theme.skin.fontDesign))
                .foregroundStyle(isCurrent
                    ? AnyShapeStyle(LinearGradient(colors: [Palette.accent, Palette.second],
                                                   startPoint: .leading, endPoint: .trailing))
                    : AnyShapeStyle(Color.primary))
                .shadow(color: isCurrent ? Palette.second.opacity(0.6) : .clear, radius: 14)
        }
    }

    private var karaoke: AttributedString {
        let words = text.split(separator: " ")
        let lit = progress.map { LyricsLook.litWords(count: words.count, progress: $0) } ?? 0
        var line = AttributedString()
        for (index, word) in words.enumerated() {
            var part = AttributedString(index == words.count - 1 ? String(word) : word + " ")
            part.swiftUI.foregroundColor = index < lit ? Palette.accent : Palette.second
            line.append(part)
        }
        return line
    }
}

/// Tells when a finger moves the list, but not when the app scrolls it.
private struct ScrollTouch: ViewModifier {
    let action: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollPhaseChange { _, phase in
                if phase == .interacting { action() }
            }
        } else {
            content.simultaneousGesture(DragGesture(minimumDistance: 8).onChanged { _ in action() })
        }
    }
}
