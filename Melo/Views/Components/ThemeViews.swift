import SwiftUI

/// Full-screen background of the current theme.
struct ThemeBackground: View {
    var body: some View {
        let look = Theme.skin
        ZStack {
            Palette.background
            drawing(look).opacity(look.backdropStrength)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func drawing(_ look: ThemeLook) -> some View {
        switch look.backdrop {
        case .plain: Color.clear
        case .gradient: GradientBackdrop()
        case .stripes: StripesBackdrop()
        case .stars: StarsBackdrop()
        case .wood: woodGrain
        case .halftone: halftone
        case .grid: grid
        case .lights: lights
        case .marble:
            if look.builtIn != nil { MarbleBackdrop() } else { WordBackdrop(word: look.backdropWord) }
        case .popStar: PopStarBackdrop()
        case .danceFloor: DanceFloorBackdrop()
        case .rain: RainBackdrop()
        }
    }

    private var woodGrain: some View {
        let color = Palette.borderSoft
        return Canvas { context, size in
            for index in 0..<Int(size.height / 14) {
                let y = CGFloat(index) * 14
                let bend = 7 * sin(Double(index) * 0.7)
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                path.addCurve(to: CGPoint(x: size.width, y: y + 5),
                              control1: CGPoint(x: size.width * 0.3, y: y + bend),
                              control2: CGPoint(x: size.width * 0.65, y: y - bend))
                context.stroke(path, with: .color(color.opacity(0.28)), lineWidth: index % 3 == 0 ? 1.5 : 0.6)
            }
        }
    }

    private var halftone: some View {
        let color = Palette.borderSoft
        return Canvas { context, size in
            // Dots shrink from the top right corner, like a printed gradient.
            let step: CGFloat = 13
            for row in 0..<26 {
                for column in 0..<26 {
                    let diameter = 7 - CGFloat(row + column) * 0.27
                    guard diameter > 0.6 else { continue }
                    let x = size.width - CGFloat(column) * step - (row.isMultiple(of: 2) ? 0 : step / 2)
                    let dot = CGRect(x: x - diameter / 2, y: CGFloat(row) * step, width: diameter, height: diameter)
                    context.fill(Path(ellipseIn: dot), with: .color(color.opacity(0.14)))
                }
            }
        }
    }

    private var grid: some View {
        let color = Palette.second
        return Canvas { context, size in
            var path = Path()
            for x in stride(from: CGFloat(0), through: size.width, by: 32) {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: CGFloat(0), through: size.height, by: 32) {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(path, with: .color(color.opacity(0.09)), lineWidth: 1)
        }
    }

    private var lights: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack {
                Ellipse().fill(Palette.accentDeep.opacity(0.32))
                    .frame(width: width * 1.1, height: 230)
                    .rotationEffect(.degrees(-22))
                    .position(x: width * 0.25, y: 90)
                Ellipse().fill(Palette.second.opacity(0.34))
                    .frame(width: width, height: 260)
                    .rotationEffect(.degrees(18))
                    .position(x: width * 0.9, y: 250)
            }
            .blur(radius: 70)
        }
    }
}

/// Illustration of the theme, used by the welcome card and the theme picker.
struct ThemeEmblem: View {
    private let look: ThemeLook
    private let size: CGFloat

    init(look: ThemeLook = Theme.skin, size: CGFloat) {
        self.look = look
        self.size = size
    }

    init(skin: AppSkin, size: CGFloat) {
        self.init(look: .original(skin), size: size)
    }

    var body: some View {
        let colors = look.colors
        ZStack {
            switch look.base {
            case .vinyl:
                VinylDisc(size: size)
                Circle().fill(colors.fill).frame(width: size * 0.36, height: size * 0.36)
                Circle().fill(colors.background).frame(width: size * 0.06, height: size * 0.06)
            case .poster:
                Rectangle().fill(colors.second).frame(width: size * 0.62, height: size * 0.62)
                    .offset(x: -size * 0.14, y: size * 0.14)
                Circle().fill(colors.fill).frame(width: size * 0.66, height: size * 0.66)
                    .overlay(Circle().strokeBorder(colors.outline, lineWidth: size * 0.04))
                    .offset(x: size * 0.14, y: -size * 0.12)
            case .arcade: arcadeBars(colors)
            case .aurora:
                Circle().fill(LinearGradient(colors: [colors.fill, colors.second],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: size * 0.8, height: size * 0.8)
                Circle().fill(.white.opacity(0.35)).frame(width: size * 0.4, height: size * 0.4)
                    .blur(radius: size * 0.1)
                    .offset(x: -size * 0.12, y: -size * 0.14)
            case .hardtekk: MonumentEmblem(size: size)
            case .whitegirl: BowEmblem(size: size)
            case .disco: MirrorBallEmblem(colors: colors, size: size)
            case .lofi: CassetteEmblem(colors: colors, size: size)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func arcadeBars(_ colors: ThemeColors) -> some View {
        HStack(alignment: .bottom, spacing: size * 0.05) {
            ForEach(Array([3, 5, 2, 6, 4].enumerated()), id: \.offset) { index, count in
                VStack(spacing: size * 0.04) {
                    ForEach(0..<count, id: \.self) { _ in
                        Rectangle()
                            .fill(index.isMultiple(of: 2) ? colors.fill : colors.second)
                            .frame(width: size * 0.13, height: size * 0.1)
                    }
                }
            }
        }
    }
}

/// Black record with its grooves, without label.
struct VinylDisc: View {
    var size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(Color(hex: 0x100D0B))
            ForEach(0..<8, id: \.self) { index in
                Circle()
                    .strokeBorder(.white.opacity(index.isMultiple(of: 3) ? 0.16 : 0.07), lineWidth: 1)
                    .padding(size * (0.03 + CGFloat(index) * 0.034))
            }
            // Light reflections: they make the rotation visible.
            Circle().fill(AngularGradient(colors: [.clear, .white.opacity(0.16), .clear, .clear,
                                                   .white.opacity(0.12), .clear], center: .center))
        }
        .frame(width: size, height: size)
    }
}
