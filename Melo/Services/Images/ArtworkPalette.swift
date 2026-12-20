import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

/// Extracts a usable accent color from an artwork image.
enum ArtworkPalette {
    private static let context = CIContext(options: [.workingColorSpace: NSNull(), .useSoftwareRenderer: false])

    /// Runs off the main thread.
    static func accentColor(for image: UIImage) async -> UIColor? {
 await Task.detached(priority: .utility) { compute(image) }.value
    }

    /// Average color of the image, then pushed into a readable range
    /// (raw averages of covers are often muddy grey/brown).
    nonisolated static func compute(_ image: UIImage) -> UIColor? {
        guard let cgImage = image.cgImage else { return nil }
        let input = CIImage(cgImage: cgImage)
 let filter = CIFilter.areaAverage()
 filter.inputImage = input
        filter.extent = input.extent
        guard let output = filter.outputImage else { return nil }

 var pixel = [UInt8](repeating: 0, count: 4)
 context.render(output, toBitmap: &pixel, rowBytes: 4,
         bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8, colorSpace: nil)
        let average = UIColor(red: CGFloat(pixel[0]) / 255, green: CGFloat(pixel[1]) / 255,
  blue: CGFloat(pixel[2]) / 255, alpha: 1)
        return normalized(average)
    }

    nonisolated static func normalized(_ color: UIColor) -> UIColor {
 var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        color.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        // Near-grey covers stay neutral instead of getting a random tint.
        let newSaturation = saturation < 0.08 ? saturation : min(max(saturation * 1.4, 0.45), 0.9)
        let newBrightness = min(max(brightness, 0.55), 0.85)
        return UIColor(hue: hue, saturation: newSaturation, brightness: newBrightness, alpha: 1)
    }
}
