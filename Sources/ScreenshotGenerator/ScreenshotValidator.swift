import CoreGraphics
import Foundation
import ImageIO
import UIKit

public struct ScreenshotValidationIssue: Sendable {
    public let filePath: String
    public let message: String

    public init(filePath: String, message: String) {
        self.filePath = filePath
        self.message = message
    }
}

public enum ScreenshotValidator {
    /// Validates a rendered image matches the ASC slot before writing to disk.
    public static func validateRenderedImage(
        _ image: UIImage,
        spec: ScreenshotDeviceSpec
    ) -> ScreenshotValidationIssue? {
        guard let cgImage = image.cgImage else {
            return ScreenshotValidationIssue(
                filePath: spec.displayName,
                message: "UIImage has no CGImage backing store."
            )
        }

        let pixelSize = CGSize(width: cgImage.width, height: cgImage.height)
        return validatePixelSize(pixelSize, spec: spec, filePath: spec.displayName)
    }

    /// Validates an on-disk PNG or JPEG against its expected ASC slot.
    public static func validateImage(at url: URL, spec: ScreenshotDeviceSpec) -> [ScreenshotValidationIssue] {
        var issues: [ScreenshotValidationIssue] = []

        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else {
            issues.append(ScreenshotValidationIssue(filePath: url.path, message: "Could not read image."))
            return issues
        }

        let pixelSize = CGSize(width: cgImage.width, height: cgImage.height)
        if let sizeIssue = validatePixelSize(pixelSize, spec: spec, filePath: url.path) {
            issues.append(sizeIssue)
        }

        let isPNG = url.pathExtension.lowercased() == "png"
        if isPNG,
           cgImage.alphaInfo != .none,
           cgImage.alphaInfo != .noneSkipLast,
           cgImage.alphaInfo != .noneSkipFirst
        {
            issues.append(
                ScreenshotValidationIssue(
                    filePath: url.path,
                    message: "PNG has alpha channel (alphaInfo: \(cgImage.alphaInfo.rawValue)). App Store Connect expects opaque RGB."
                )
            )
        }

        return issues
    }

    /// Backward-compatible alias for `validateImage`.
    public static func validatePNG(at url: URL, spec: ScreenshotDeviceSpec) -> [ScreenshotValidationIssue] {
        validateImage(at: url, spec: spec)
    }

    /// Scans generated screenshot folders and reports ASC mismatches.
    public static func validateStoreImagesDirectory(
        _ directory: URL,
        devices: [ScreenshotDeviceSpec] = ScreenshotDeviceSpec.appStoreDefaults
    ) -> [ScreenshotValidationIssue] {
        var issues: [ScreenshotValidationIssue] = []

        for spec in devices {
            let folder = directory.appendingPathComponent(spec.relativeFolderPath)
            guard let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else {
                continue
            }

            for file in files where isScreenshotFile(file) {
                issues.append(contentsOf: validateImage(at: file, spec: spec))
            }
        }

        let legacyFolder = directory.appendingPathComponent("iPhone")
        if let legacyFiles = try? FileManager.default.contentsOfDirectory(at: legacyFolder, includingPropertiesForKeys: nil) {
            let loosePNGs = legacyFiles.filter { isScreenshotFile($0) }
            if !loosePNGs.isEmpty, let spec63 = devices.first(where: { $0.id == "iphone-6.3" }) {
                for file in loosePNGs {
                    issues.append(
                        ScreenshotValidationIssue(
                            filePath: file.path,
                            message: "Legacy flat iPhone/ file — upload to ASC \"6.3\" Display\" via iPhone/6.3/."
                        )
                    )
                    issues.append(contentsOf: validateImage(at: file, spec: spec63))
                }
            }
        }

        return issues
    }

    private static func isScreenshotFile(_ url: URL) -> Bool {
        switch url.pathExtension.lowercased() {
        case "png", "jpg", "jpeg": true
        default: false
        }
    }

    private static func validatePixelSize(
        _ pixelSize: CGSize,
        spec: ScreenshotDeviceSpec,
        filePath: String
    ) -> ScreenshotValidationIssue? {
        let width = Int(pixelSize.width.rounded())
        let height = Int(pixelSize.height.rounded())

        let matches = spec.acceptedPixelSizes.contains { accepted in
            Int(accepted.width) == width && Int(accepted.height) == height
        }

        guard matches else {
            let accepted = spec.acceptedPixelSizes
                .map { "\(Int($0.width))×\(Int($0.height))" }
                .joined(separator: ", ")
            return ScreenshotValidationIssue(
                filePath: filePath,
                message: "\(spec.displayName): got \(width)×\(height), expected one of [\(accepted)]."
            )
        }

        return nil
    }
}
