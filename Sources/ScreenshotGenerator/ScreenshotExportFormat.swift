import CoreGraphics
import Foundation

/// Output format for App Store screenshots. JPEG is the default for smaller git-friendly files.
public enum ScreenshotExportFormat: Sendable, Equatable {
    /// Lossless PNG — larger files, best text sharpness.
    case png
    /// Lossy JPEG: ASC-accepted, typically 70 to 90 % smaller than PNG.
    case jpeg(quality: CGFloat)

    /// Default: JPEG at 0.85. Below 0.83 ImageIO switches to a coarser encoding that softens UI text.
    public static let `default`: ScreenshotExportFormat = .jpeg(quality: 0.85)

    public var fileExtension: String {
        switch self {
        case .png: "png"
        case .jpeg: "jpg"
        }
    }

    var uniformTypeIdentifier: String {
        switch self {
        case .png: "public.png"
        case .jpeg: "public.jpeg"
        }
    }
}
