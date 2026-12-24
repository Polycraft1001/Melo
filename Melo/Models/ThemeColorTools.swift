import UIKit

/// Pure color math on 0xRRGGBB values: contrast, mixing, readable variants.
enum ThemeContrast {
    /// WCAG minimum for normal text.
    static let minimum = 4.5

    static func luminance(_ hex: UInt32) -> Double {
        func linear(_ shift: UInt32) -> Double {
            let value = Double((hex >> shift) & 0xFF) / 255
            return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(16) + 0.7152 * linear(8) + 0.0722 * linear(0)
    }

    static func ratio(_ first: UInt32, _ second: UInt32) -> Double {
        let a = luminance(first), b = luminance(second)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// `amount` 0 gives `from`, 1 gives `to`.
    static func mix(_ from: UInt32, _ to: UInt32, _ amount: Double) -> UInt32 {
        func channel(_ shift: UInt32) -> UInt32 {
            let start = Double((from >> shift) & 0xFF), end = Double((to >> shift) & 0xFF)
            return UInt32(min(max((start + (end - start) * amount).rounded(), 0), 255)) << shift
        }
        return channel(16) | channel(8) | channel(0)
    }

    /// Closest variant of `color` that can be read against `other`.
    static func readable(_ color: UInt32, against other: UInt32) -> UInt32 {
        let target: UInt32 = ratio(0xFFFFFF, other) > ratio(0x000000, other) ? 0xFFFFFF : 0x000000
        for step in 0...20 {
            let candidate = mix(color, target, Double(step) / 20)
            if ratio(candidate, other) >= minimum { return candidate }
        }
        return target
    }
}

extension UIColor {
    /// 0xRRGGBB value, without opacity. Colors outside sRGB are clamped.
    var hexValue: UInt32 {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        func byte(_ value: CGFloat) -> UInt32 { UInt32((min(max(value, 0), 1) * 255).rounded()) }
        return byte(red) << 16 | byte(green) << 8 | byte(blue)
    }
}
