import SwiftUI
import UIKit
import WidgetKit

/// Look of the widgets for each theme of the app (dark variant, same accents).
enum WidgetSkin: String {
    case vinyl, poster, arcade, aurora

    static var current: WidgetSkin { WidgetSkin(rawValue: SharedTheme.current) ?? .vinyl }

    var background: Color {
        switch self {
        case .vinyl: Color(red: 26 / 255, green: 18 / 255, blue: 13 / 255)
        case .poster: Color(red: 20 / 255, green: 20 / 255, blue: 20 / 255)
        case .arcade: Color(red: 8 / 255, green: 6 / 255, blue: 26 / 255)
 case .aurora: Color(red: 10 / 255, green: 18 / 255, blue: 36 / 255)
 }
    }

    /// Second color of the background gradient.
    var glow: Color {
        switch self {
        case .vinyl: Color(red: 74 / 255, green: 44 / 255, blue: 24 / 255)
        case .poster: Color(red: 38 / 255, green: 36 / 255, blue: 34 / 255)
        case .arcade: Color(red: 52 / 255, green: 20 / 255, blue: 92 / 255)
        case .aurora: Color(red: 28 / 255, green: 74 / 255, blue: 98 / 255)
        }
    }

    var accent: Color {
 switch self {
        case .vinyl: Color(red: 233 / 255, green: 162 / 255, blue: 59 / 255)
        case .poster: Color(red: 1, green: 106 / 255, blue: 85 / 255)
        case .arcade: Color(red: 1, green: 92 / 255, blue: 200 / 255)
        case .aurora: Color(red: 143 / 255, green: 240 / 255, blue: 208 / 255)
 }
    }

    var secondary: Color { .white.opacity(0.68) }

    func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        switch self {
        case .vinyl: .system(size: size, weight: weight, design: .serif)
        case .poster: .system(size: size, weight: weight).width(.condensed)
        case .arcade: .system(size: size * 0.92, weight: weight, design: .monospaced)
        case .aurora: .system(size: size, weight: weight, design: .rounded)
        }
    }

    var titleWeight: Font.Weight {
        switch self {
 case .vinyl, .arcade: .bold
        case .poster: .black
        case .aurora: .medium
 }
    }

    /// Shape of covers and buttons, scaled to their size.
    func shape(side: CGFloat) -> AnyShape {
        switch self {
 case .vinyl: AnyShape(RoundedRectangle(cornerRadius: side * 0.08, style: .continuous))
        case .poster: AnyShape(Rectangle())
        case .arcade: AnyShape(CutCorners(cut: side * 0.14))
 case .aurora: AnyShape(RoundedRectangle(cornerRadius: side * 0.24, style: .continuous))
 }
    }

    var buttonShape: AnyShape {
        switch self {
        case .vinyl, .aurora: AnyShape(Circle())
 case .poster: AnyShape(Rectangle())
        case .arcade: AnyShape(CutCorners(cut: 8))
        }
    }
}

/// Two opposite corners cut, like the arcade panels of the app.
struct CutCorners: Shape {
    var cut: CGFloat

    func path(in r: CGRect) -> Path {
        let c = min(cut, min(r.width, r.height) / 2)
        var path = Path()
 path.move(to: CGPoint(x: r.minX + c, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
        path.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
 path.addLine(to: CGPoint(x: r.minX, y: r.maxY))
 path.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
        path.closeSubpath()
 return path
    }
}

// MARK: - Background

struct WidgetBackdrop: View {
    let skin: WidgetSkin

    var body: some View {
        ZStack {
     LinearGradient(colors: [skin.glow, skin.background], startPoint: .topTrailing, endPoint: .bottomLeading)
     Canvas { context, size in draw(in: &context, size: size) }
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        switch skin {
 case .vinyl:
     // Record grooves coming from the corner.
     let center = CGPoint(x: size.width, y: 0)
     for radius in stride(from: 24.0, to: size.width * 0.9, by: 9) {
  let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
         context.stroke(Path(ellipseIn: rect), with: .color(skin.accent.opacity(0.09)), lineWidth: 1)
     }
        case .poster:
     // Printed dots, larger near the corner.
     let step = 11.0
     for x in stride(from: size.width * 0.45, through: size.width, by: step) {
  for y in stride(from: 0, through: size.height * 0.6, by: step) {
      let strength = (x / size.width - 0.45) * (1 - y / (size.height * 0.6))
      let dot = max(0, strength) * 13
      context.fill(Path(ellipseIn: CGRect(x: x - dot / 2, y: y - dot / 2, width: dot, height: dot)),
     with: .color(skin.accent.opacity(0.35)))
  }
     }
        case .arcade:
     // Neon grid.
     var grid = Path()
            for x in stride(from: 0, through: size.width, by: 18) {
  grid.move(to: CGPoint(x: x, y: 0))
         grid.addLine(to: CGPoint(x: x, y: size.height))
     }
     for y in stride(from: 0, through: size.height, by: 18) {
  grid.move(to: CGPoint(x: 0, y: y))
         grid.addLine(to: CGPoint(x: size.width, y: y))
     }
     context.stroke(grid, with: .color(skin.accent.opacity(0.10)), lineWidth: 0.5)
        case .aurora:
     // Two soft lights.
     let lights: [(CGPoint, Color)] = [
         (CGPoint(x: size.width * 0.85, y: size.height * 0.05), skin.accent.opacity(0.38)),
  (CGPoint(x: size.width * 0.35, y: 0), Color(red: 0.55, green: 0.45, blue: 1).opacity(0.32)),
     ]
     for (center, color) in lights {
  context.fill(Path(CGRect(origin: .zero, size: size)),
        with: .radialGradient(Gradient(colors: [color, .clear]), center: center,
  startRadius: 0, endRadius: size.width * 0.55))
     }
        }
    }
}

// MARK: - Artwork

struct WidgetCover: View {
    let id: String?
    let side: CGFloat
    let skin: WidgetSkin

    var body: some View {
        content
            .frame(width: side, height: side)
     .clipShape(skin.shape(side: side))
     .overlay { skin.shape(side: side).stroke(.white.opacity(0.14), lineWidth: 1) }
     .accessibilityHidden(true)
    }

    @ViewBuilder private var content: some View {
        if let image = Self.image(for: id) {
     Image(uiImage: image).resizable().scaledToFill()
        } else {
            ZStack {
         LinearGradient(colors: [skin.accent, skin.glow], startPoint: .topLeading, endPoint: .bottomTrailing)
         Image(systemName: "music.note")
      .font(.system(size: side * 0.38, weight: .bold))
      .foregroundStyle(.white.opacity(0.9))
     }
 }
    }

    static func image(for id: String?) -> UIImage? {
        guard let id, let path = WidgetArtwork.url(for: id)?.path else { return nil }
 return UIImage(contentsOfFile: path)
    }
}

/// Main cover, with one detail per theme: record, hard shadow or neon glow.
struct HeroCover: View {
    let id: String?
    let side: CGFloat
    let skin: WidgetSkin

    var body: some View {
        switch skin {
        case .vinyl:
     ZStack(alignment: .leading) {
  record.offset(x: side * 0.24)
         WidgetCover(id: id, side: side, skin: skin).shadow(color: .black.opacity(0.5), radius: 5, x: 2)
     }
     .frame(width: side * 1.2, alignment: .leading)
        case .poster:
     WidgetCover(id: id, side: side - 6, skin: skin)
         .background { Rectangle().fill(skin.accent).offset(x: 6, y: 6) }
         .frame(width: side, height: side, alignment: .topLeading)
 case .arcade, .aurora:
     WidgetCover(id: id, side: side, skin: skin)
         .shadow(color: skin.accent.opacity(0.45), radius: 9)
        }
    }

    private var record: some View {
        ZStack {
     Circle().fill(.black)
     ForEach(1..<5) { ring in
  Circle().stroke(.white.opacity(0.13), lineWidth: 0.7).padding(CGFloat(ring) * side * 0.065)
     }
     Circle().fill(skin.accent).frame(width: side * 0.3)
     Circle().fill(.black).frame(width: side * 0.05)
        }
 .frame(width: side * 0.94, height: side * 0.94)
        .accessibilityHidden(true)
    }
}

// MARK: - Progress and buttons

/// Moves on its own while playing: no timeline update needed.
struct PlaybackProgress: View {
    let isPlaying: Bool
    let startedAt: Date?
    let elapsed: Double
    let duration: Double?
    let tint: Color

    var body: some View {
        if let duration, duration > 0 {
     if isPlaying, let startedAt {
  ProgressView(timerInterval: startedAt...startedAt.addingTimeInterval(duration), countsDown: false) {
      EmptyView()
         } currentValueLabel: {
      EmptyView()
  }
         .tint(tint)
     } else {
  ProgressView(value: min(max(elapsed, 0), duration), total: duration).tint(tint)
     }
        }
    }
}

struct PlayButton: View {
    let isPlaying: Bool
    let side: CGFloat
    let skin: WidgetSkin

    var body: some View {
        Button(intent: TogglePlayPauseIntent()) {
     Image(systemName: isPlaying ? "pause.fill" : "play.fill")
         .font(.system(size: side * 0.42, weight: .bold))
  .foregroundStyle(skin.background)
         .frame(width: side, height: side)
         .background(skin.accent, in: skin.buttonShape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(isPlaying ? "Pause" : "Lecture"))
    }
}

struct TransportControls: View {
    let isPlaying: Bool
    let skin: WidgetSkin
    var side: CGFloat = 34

    var body: some View {
 HStack(spacing: 14) {
     Button(intent: PreviousTrackIntent()) { icon("backward.fill") }
         .accessibilityLabel(Text("Précédent"))
     PlayButton(isPlaying: isPlaying, side: side, skin: skin)
     Button(intent: NextTrackIntent()) { icon("forward.fill") }
         .accessibilityLabel(Text("Suivant"))
        }
 .buttonStyle(.plain)
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
     .font(.system(size: side * 0.44, weight: .semibold))
     .foregroundStyle(.white)
     .frame(width: side * 0.9, height: side)
     .contentShape(Rectangle())
    }
}
