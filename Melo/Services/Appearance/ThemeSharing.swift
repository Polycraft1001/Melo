import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

/// Themes as a file, a `melo://theme` link or a QR code containing that link.
enum ThemeSharing {
    enum SharingError: LocalizedError {
        case unreadable, newerVersion, noCode

        var errorDescription: String? {
            switch self {
            case .unreadable: String(localized: "Ce contenu n'est pas un thème Melo.")
            case .newerVersion: String(localized: "Ce thème vient d'une version plus récente de Melo.")
            case .noCode: String(localized: "Aucun QR code de thème trouvé dans cette image.")
            }
        }
    }

    private struct Envelope: Codable {
        var format = "melo-theme"
        var version = 1
        var theme: CustomTheme
    }

    private static let currentVersion = 1
    /// Far above a real theme: larger contents are refused without being read.
    private static let sizeLimit = 64_000
    private static let linkLimit = 4_000

    // MARK: - File

    static func data(for theme: CustomTheme) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(Envelope(theme: theme.sanitized()))
    }

    /// The result always has a new identifier: importing never replaces a theme.
    static func theme(from data: Data) throws -> CustomTheme {
        guard data.count <= sizeLimit, let envelope = try? JSONDecoder().decode(Envelope.self, from: data),
              envelope.format == "melo-theme" else { throw SharingError.unreadable }
        guard envelope.version <= currentVersion else { throw SharingError.newerVersion }
        var theme = envelope.theme
        theme.id = UUID()
        return theme
    }

    /// Temporary file, for the share sheet.
    static func writeFile(for theme: CustomTheme) throws -> URL {
        let name = theme.name.map { $0.isLetter || $0.isNumber ? $0 : "-" }
        let url = FileManager.default.temporaryDirectory.appending(path: "Theme-\(String(name)).json")
        try data(for: theme).write(to: url, options: .atomic)
        return url
    }

    // MARK: - Link

    static func link(for theme: CustomTheme) throws -> URL {
        let packed = try (data(for: theme) as NSData).compressed(using: .zlib) as Data
        let text = packed.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        guard let url = URL(string: "melo://theme?d=\(text)") else { throw SharingError.unreadable }
        return url
    }

    static func isThemeLink(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "melo" && url.host()?.lowercased() == "theme"
    }

    static func theme(from link: URL) throws -> CustomTheme {
        guard isThemeLink(link), link.absoluteString.count <= linkLimit,
              let items = URLComponents(url: link, resolvingAgainstBaseURL: false)?.queryItems,
              var text = items.first(where: { $0.name == "d" })?.value else { throw SharingError.unreadable }
        text = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        text += String(repeating: "=", count: (4 - text.count % 4) % 4)
        guard let packed = Data(base64Encoded: text),
              let unpacked = try? (packed as NSData).decompressed(using: .zlib) as Data else {
            throw SharingError.unreadable
        }
        return try theme(from: unpacked)
    }

    // MARK: - QR code

    static func qrCode(for theme: CustomTheme) -> UIImage? {
        guard let link = try? link(for: theme) else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(link.absoluteString.utf8)
        filter.correctionLevel = "L"
        guard let code = filter.outputImage else { return nil }
        let scaled = code.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let image = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        // White margin, needed by scanners.
        let margin: CGFloat = 40
        let side = CGFloat(image.width) + margin * 2
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
            UIImage(cgImage: image).draw(in: CGRect(x: margin, y: margin,
                                                    width: side - margin * 2, height: side - margin * 2))
        }
    }

    /// Reads a photo or a screenshot of a QR code.
    static func theme(inImage data: Data) throws -> CustomTheme {
        guard let image = CIImage(data: data),
              let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil,
                                        options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]) else {
            throw SharingError.noCode
        }
        let links = detector.features(in: image)
            .compactMap { ($0 as? CIQRCodeFeature)?.messageString }
            .compactMap { URL(string: $0) }
        guard let link = links.first(where: isThemeLink) else { throw SharingError.noCode }
        return try theme(from: link)
    }
}
