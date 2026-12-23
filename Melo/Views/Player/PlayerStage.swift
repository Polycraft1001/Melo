import SwiftUI

/// Cover area of the full player, different in every theme.
struct PlayerStage: View {
    let size: CGFloat

    @Environment(PlayerViewModel.self) private var player

    var body: some View {
        let url = player.track?.artworkURL
 ZStack {
     switch Theme.skin {
            case .vinyl:
  Turntable(url: url, size: size, isPlaying: player.isPlaying, progress: player.progress)
     case .poster:
  ArtworkView(url: url, size: size * 0.86, cornerStyle: .theme)
      .overlay(Rectangle().strokeBorder(Palette.borderSoft, lineWidth: 4))
      .background { Rectangle().fill(Palette.accentDeep).offset(x: 14, y: 14) }
      .rotationEffect(.degrees(player.isPlaying ? -3 : 0))
     case .arcade:
  ArcadeScreen(url: url, size: size * 0.88)
     case .aurora:
         ArtworkView(url: url, size: size * 0.84, cornerStyle: .theme)
      .background {
          ArtworkView(url: url, size: size * 0.84, cornerStyle: .theme)
       .blur(radius: 44)
       .opacity(player.isPlaying ? 0.9 : 0.3)
      }
      .scaleEffect(player.isPlaying ? 1 : 0.92)
        case .hardtekk: MonumentStage(track: player.track, size: size * 0.96, isPlaying: player.isPlaying)
        case .whitegirl: PopStarStage(url: url, size: size, isPlaying: player.isPlaying)
        case .disco: MirrorBallStage(url: url, size: size, isPlaying: player.isPlaying)
        case .lofi: CassetteStage(url: url, size: size, isPlaying: player.isPlaying,
         progress: min(max(player.progress, 0), 1))
     }
        }
        .frame(width: size, height: size)
        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: player.isPlaying)
    }
}

/// Spinning record with the cover as its label. The arm moves inwards with the track.
private struct Turntable: View {
    let url: URL?
    let size: CGFloat
    let isPlaying: Bool
    let progress: Double

    /// Angle when the record was last started or stopped.
    @State private var baseAngle = 0.0
    @State private var startedAt: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let degreesPerSecond = 60.0

    var body: some View {
        let disc = size * 0.92
        ZStack {
     TimelineView(.animation(minimumInterval: 1 / 30, paused: startedAt == nil)) { context in
  ZStack {
      VinylDisc(size: disc)
      ArtworkView(url: url, size: disc * 0.46, cornerStyle: .circle)
      Circle().fill(Palette.background).frame(width: disc * 0.03, height: disc * 0.03)
         }
  .rotationEffect(.degrees(angle(at: context.date)))
     }
     arm
        }
 .frame(width: size, height: size)
 .onChange(of: isPlaying && !reduceMotion, initial: true) { _, spins in
     if spins {
  startedAt = .now
     } else {
  baseAngle = angle(at: .now)
         startedAt = nil
     }
        }
    }

    private func angle(at date: Date) -> Double {
        let elapsed = startedAt.map { max(0, date.timeIntervalSince($0)) } ?? 0
 return (baseAngle + elapsed * Self.degreesPerSecond).truncatingRemainder(dividingBy: 360)
    }

    private var arm: some View {
        // Parked outside the record when paused.
        let degrees = isPlaying ? 14 + 16 * progress : 2
        return VStack(spacing: 0) {
     Capsule().fill(Color(hex: 0xD9CBB8)).frame(width: 5, height: size * 0.5)
     RoundedRectangle(cornerRadius: 3).fill(Palette.accentDeep).frame(width: 14, height: 26)
        }
        .overlay(alignment: .top) {
     Circle().fill(Color(hex: 0x8C7A66)).frame(width: 30, height: 30)
  .overlay(Circle().fill(Color(hex: 0xD9CBB8)).frame(width: 12, height: 12))
  .offset(y: -15)
        }
        .rotationEffect(.degrees(degrees), anchor: .top)
        .shadow(color: .black.opacity(0.4), radius: 4, x: 2, y: 3)
        .position(x: size * 0.94, y: size * 0.33)
        .allowsHitTesting(false)
    }
}

/// Cover behind scanlines, framed by neon corners.
private struct ArcadeScreen: View {
    let url: URL?
    let size: CGFloat

    var body: some View {
 let shape = Theme.skin.artworkShape(for: size)
 ArtworkView(url: url, size: size, cornerStyle: .theme)
            .overlay {
         Canvas { context, canvas in
      for y in stride(from: CGFloat(0), to: canvas.height, by: 4) {
   context.fill(Path(CGRect(x: 0, y: y, width: canvas.width, height: 1.2)),
  with: .color(.black.opacity(0.28)))
      }
  }
         .clipShape(shape)
         .allowsHitTesting(false)
     }
     .overlay(shape.strokeBorder(Palette.second, lineWidth: 3))
     .shadow(color: Palette.second.opacity(0.55), radius: 16)
    }
}

/// Seek bar of the current theme: groove, ink bar, LED meter or wave.
struct ThemeScrubber: View {
    @Environment(PlayerViewModel.self) private var player
    @State private var isDragging = false

    var body: some View {
 // Read here, not in the Canvas closure, so that changes are observed.
        let progress = min(max(player.progress, 0), 1)
        let skin = Theme.skin
        GeometryReader { proxy in
     Canvas { context, size in
         switch skin {
  case .vinyl: drawGroove(in: context, size: size, progress: progress)
  case .poster: drawInkBar(in: context, size: size, progress: progress)
         case .arcade: drawMeter(in: context, size: size, progress: progress)
  case .aurora: drawWave(in: context, size: size, progress: progress)
        case .hardtekk: ScrubberArt.halftone(in: context, size: size, progress: progress, isDragging: isDragging)
        case .whitegirl: ScrubberArt.gloss(in: context, size: size, progress: progress, isDragging: isDragging)
        case .disco: ScrubberArt.lights(in: context, size: size, progress: progress, isDragging: isDragging)
        case .lofi: ScrubberArt.tape(in: context, size: size, progress: progress, isDragging: isDragging)
  }
     }
     .contentShape(Rectangle())
     .gesture(DragGesture(minimumDistance: 0)
         .onChanged { value in
      isDragging = true
      player.beginScrubbing(at: Self.fraction(x: value.location.x, width: proxy.size.width))
  }
         .onEnded { _ in
      isDragging = false
      player.endScrubbing()
  })
 }
        .frame(height: 44)
        .accessibilityElement()
        .accessibilityLabel(Text("Position de lecture"))
        .accessibilityValue(Text("\(player.elapsedText) sur \(DurationFormatter.string(from: player.duration))"))
        .accessibilityAdjustableAction { direction in
     player.skip(by: direction == .increment ? 10 : -10)
 }
    }

    static func fraction(x: CGFloat, width: CGFloat) -> Double {
        guard width > 0 else { return 0 }
        return min(max(Double(x / width), 0), 1)
    }

    private var idle: GraphicsContext.Shading { .color(.primary.opacity(0.25)) }

    private func drawGroove(in context: GraphicsContext, size: CGSize, progress: Double) {
 let y = size.height / 2
        let x = size.width * progress
        context.fill(Path(roundedRect: CGRect(x: 0, y: y - 2, width: size.width, height: 4), cornerRadius: 2), with: idle)
 context.fill(Path(roundedRect: CGRect(x: 0, y: y - 2, width: x, height: 4), cornerRadius: 2), with: .style(.tint))
        // Fader knob, kept inside the bar.
 let height: CGFloat = isDragging ? 34 : 26
        let knobX = min(max(x, 7), max(size.width - 7, 7))
 let knob = CGRect(x: knobX - 7, y: y - height / 2, width: 14, height: height)
        context.fill(Path(roundedRect: knob, cornerRadius: 4), with: .style(.tint))
        context.fill(Path(CGRect(x: knobX - 1, y: knob.minY + 5, width: 2, height: height - 10)), with: .color(.black.opacity(0.55)))
    }

    private func drawInkBar(in context: GraphicsContext, size: CGSize, progress: Double) {
        let height: CGFloat = isDragging ? 28 : 20
        let frame = CGRect(x: 0, y: (size.height - height) / 2, width: size.width, height: height)
 context.fill(Path(CGRect(x: 0, y: frame.minY, width: size.width * progress, height: height)), with: .style(.tint))
        context.stroke(Path(frame.insetBy(dx: 1.5, dy: 1.5)), with: .color(.primary), lineWidth: 3)
    }

    private func drawMeter(in context: GraphicsContext, size: CGSize, progress: Double) {
        let count = 32
 let step = size.width / CGFloat(count)
        for index in 0..<count {
     let isOn = Double(index) / Double(count) < progress
     let height: CGFloat = isDragging && isOn ? 32 : 22
     let cell = CGRect(x: CGFloat(index) * step, y: (size.height - height) / 2, width: step - 3, height: height)
     context.fill(Path(cell), with: isOn ? .style(.tint) : idle)
        }
    }

    private func drawWave(in context: GraphicsContext, size: CGSize, progress: Double) {
        let x = size.width * progress
 let amplitude: CGFloat = isDragging ? 13 : 8
        func y(_ position: CGFloat) -> CGFloat {
     size.height / 2 + amplitude * sin(position / 13) * sin(position / 61 + 0.6)
        }
        var played = Path(), rest = Path()
        played.move(to: CGPoint(x: 0, y: y(0)))
        rest.move(to: CGPoint(x: x, y: y(x)))
        for position in stride(from: CGFloat(0), through: size.width, by: 2) {
     let point = CGPoint(x: position, y: y(position))
     if position <= x { played.addLine(to: point) } else { rest.addLine(to: point) }
        }
        context.stroke(rest, with: idle, style: StrokeStyle(lineWidth: 3, lineCap: .round))
        context.stroke(played, with: .style(.tint), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        context.fill(Path(ellipseIn: CGRect(x: x - 8, y: y(x) - 8, width: 16, height: 16)), with: .style(.tint))
    }
}
