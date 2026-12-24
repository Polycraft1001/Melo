import SwiftUI

// Backgrounds that only exist in the theme editor.

struct GradientBackdrop: View {
    var body: some View {
        LinearGradient(colors: [Palette.accentDeep.opacity(0.42), Palette.second.opacity(0.18), .clear],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct StripesBackdrop: View {
    var body: some View {
        let first = Palette.accentDeep, second = Palette.second
        Canvas { context, size in
            let step: CGFloat = 44
            var index = 0
            for x in stride(from: -size.height, through: size.width, by: step) {
                var band = Path()
                band.move(to: CGPoint(x: x, y: size.height))
                band.addLine(to: CGPoint(x: x + size.height, y: 0))
                context.stroke(band, with: .color((index.isMultiple(of: 2) ? first : second).opacity(0.13)), lineWidth: 14)
                index += 1
            }
        }
    }
}

struct StarsBackdrop: View {
    var body: some View {
        let glow = Palette.accentDeep, star = Palette.accent, bright = Palette.second
        ZStack {
            RadialGradient(colors: [glow.opacity(0.26), .clear], center: .top, startRadius: 0, endRadius: 420)
            Canvas { context, size in
                for index in 0..<110 {
                    let x = CGFloat((index * 73) % 211) / 210 * size.width
                    let y = CGFloat((index * 97) % 199) / 198 * size.height
                    let isBright = index.isMultiple(of: 9)
                    let side: CGFloat = isBright ? 11 : CGFloat(1 + index % 3)
                    let box = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
                    context.fill(isBright ? SparkleShape().path(in: box) : Path(ellipseIn: box),
                                 with: .color((isBright ? bright : star).opacity(isBright ? 0.6 : 0.4)))
                }
            }
        }
    }
}

/// Marble background with a word chosen by the user.
struct WordBackdrop: View {
    let word: String

    var body: some View {
        let ink = Palette.second
        ZStack(alignment: .top) {
            RadialGradient(colors: [ink.opacity(0.2), .clear], center: .topTrailing, startRadius: 0, endRadius: 460)
            GiantWord(word: word, color: ink.opacity(0.12))
                .frame(height: 330)
                .padding(.horizontal, 10)
                .padding(.top, 50)
            FilmGrain(count: 2_400)
        }
    }
}
