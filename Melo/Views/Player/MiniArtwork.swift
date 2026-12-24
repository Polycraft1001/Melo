import SwiftUI

/// Small cover of the mini player: spinning record, CD or cassette, depending on the theme.
struct MiniArtwork: View {
    let url: URL?
    let size: CGFloat
    let isPlaying: Bool

    var body: some View {
        switch Theme.skin.stage {
        case .turntable:
            Spinning(isRunning: isPlaying) {
                ZStack {
                    VinylDisc(size: size)
                    ArtworkView(url: url, size: size * 0.6, cornerStyle: .circle)
                    Circle().fill(Palette.background).frame(width: size * 0.08, height: size * 0.08)
                }
            }
        case .disc:
            Spinning(isRunning: isPlaying, degreesPerSecond: 80) {
                ZStack {
                    ShinyDisc(size: size)
                    ArtworkView(url: url, size: size * 0.7, cornerStyle: .circle)
                    Circle().fill(.white).frame(width: size * 0.14, height: size * 0.14)
                }
            }
        case .mirrorBall:
            Spinning(isRunning: isPlaying, degreesPerSecond: 20) {
                ArtworkView(url: url, size: size, cornerStyle: .circle)
                    .overlay(Circle().strokeBorder(Palette.accentDeep,
                                                   style: StrokeStyle(lineWidth: size * 0.08, dash: [size * 0.1, 1.5])))
            }
        case .cassette:
            ArtworkView(url: url, size: size, cornerStyle: .theme)
                .overlay(alignment: .bottom) {
                    HStack(spacing: size * 0.12) {
                        CassetteReel(size: size * 0.24, isRunning: isPlaying)
                        CassetteReel(size: size * 0.24, isRunning: isPlaying)
                    }
                    .padding(.horizontal, size * 0.07)
                    .padding(.vertical, size * 0.04)
                    .background(Capsule().fill(.black.opacity(0.65)))
                    .padding(.bottom, size * 0.05)
                }
        default:
            ArtworkView(url: url, size: size, cornerStyle: .theme)
        }
    }
}

/// Progress of the mini player: small version of the seek bar of the theme.
struct MiniProgressBar: View {
    let progress: Double
    static let height: CGFloat = 6

    var body: some View {
        let kind = Theme.skin.scrubber
        let played = Palette.accent, rest = Palette.borderSoft
        let part = min(max(progress, 0), 1)
        Canvas { context, size in
            Self.draw(kind, progress: part, in: context, size: size, played: played, rest: rest)
        }
        .frame(height: Self.height)
        .accessibilityHidden(true)
    }

    private static func draw(_ kind: ThemeScrubberKind, progress: Double, in context: GraphicsContext, size: CGSize,
                             played: Color, rest: Color) {
        let x = size.width * CGFloat(progress)
        let middle = size.height / 2
        func line(_ thickness: CGFloat) {
            let y = size.height - thickness
            context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: thickness)), with: .color(rest))
            context.fill(Path(CGRect(x: 0, y: y, width: x, height: thickness)), with: .color(played))
        }
        /// Row of identical marks.
        func marks(step: CGFloat, side: CGFloat, round: Bool) {
            var on = Path(), off = Path()
            for start in stride(from: CGFloat(0), to: size.width, by: step) {
                let height = round ? side : size.height - 1
                let box = CGRect(x: start + (step - side) / 2, y: middle - height / 2, width: side, height: height)
                let mark = round ? Path(ellipseIn: box) : Path(box)
                if start < x { on.addPath(mark) } else { off.addPath(mark) }
            }
            context.fill(off, with: .color(rest))
            context.fill(on, with: .color(played))
        }
        switch kind {
        case .line: line(2)
        case .gloss: line(4)
        case .ink: line(size.height)
        case .groove, .tape:
            line(2)
            let knob = CGRect(x: min(max(x - 3, 0), max(size.width - 6, 0)), y: 0, width: 6, height: size.height)
            context.fill(Path(roundedRect: knob, cornerRadius: 2), with: .color(played))
        case .meter: marks(step: 8, side: 6, round: false)
        case .halftone: marks(step: 5, side: 3.5, round: true)
        case .lights: marks(step: 11, side: 5, round: true)
        case .wave:
            var on = Path(), off = Path()
            func height(at position: CGFloat) -> CGFloat { middle + 2 * sin(position / 6) }
            on.move(to: CGPoint(x: 0, y: height(at: 0)))
            off.move(to: CGPoint(x: x, y: height(at: x)))
            for position in stride(from: CGFloat(0), through: size.width, by: 2) {
                let point = CGPoint(x: position, y: height(at: position))
                if position <= x { on.addLine(to: point) } else { off.addLine(to: point) }
            }
            context.stroke(off, with: .color(rest), lineWidth: 1.5)
            context.stroke(on, with: .color(played), lineWidth: 2)
        }
    }
}
