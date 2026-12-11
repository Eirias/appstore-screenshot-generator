import CoreGraphics
import ImageIO
@testable import ScreenshotGenerator
import UIKit
import XCTest

/// Guards that the generator only emits App Store Connect sizes, always the largest per class.
final class ScreenshotASCSizeTests: XCTestCase {
    private let allSpecs = ScreenshotDeviceSpec.appStoreDefaults + ScreenshotDeviceSpec.appStoreWatch

    func testExactOutputSizePerClass() {
        let expected: [String: CGSize] = [
            "iphone-6.3": CGSize(width: 1206, height: 2622),
            "iphone-duo-folded": CGSize(width: 1398, height: 2034),
            "iphone-duo-unfolded": CGSize(width: 2007, height: 2853),
            "ipad-13": CGSize(width: 2752, height: 2064),
            "watch": CGSize(width: 422, height: 514),
        ]
        let actual = Dictionary(uniqueKeysWithValues: allSpecs.map { ($0.id, $0.primaryPixelSize) })
        XCTAssertEqual(actual, expected)
    }

    func testEverySpecEmitsTheLargestAcceptedSize() {
        for spec in allSpecs {
            let output = spec.primaryPixelSize
            XCTAssertTrue(spec.acceptedPixelSizes.contains(output), "\(spec.id) emits a size ASC does not accept")
            let largestArea = spec.acceptedPixelSizes.map { $0.width * $0.height }.max() ?? 0
            XCTAssertEqual(output.width * output.height, largestArea, "\(spec.id) does not emit its largest accepted size")
        }
    }

    func testWatchIsASingleSlot() {
        XCTAssertEqual(ScreenshotDeviceSpec.appStoreWatch.count, 1)
        XCTAssertEqual(ScreenshotDeviceSpec.appStoreWatch[0].acceptedPixelSizes.count, 6)
    }

    func testDefaultExportIsJPEG085() {
        XCTAssertEqual(ScreenshotExportFormat.default, .jpeg(quality: 0.85))
    }

    @MainActor
    func testEncodedFileIsOpaqueSRGBAtExactSizeForEverySpec() throws {
        for spec in allSpecs {
            let format = UIGraphicsImageRendererFormat()
            format.scale = spec.scale
            let image = UIGraphicsImageRenderer(size: spec.pointSize, format: format).image { context in
                UIColor.systemTeal.setFill()
                context.fill(CGRect(origin: .zero, size: spec.pointSize))
            }

            let data = try XCTUnwrap(appStoreImageData(from: image, format: .default), spec.id)
            let source = try XCTUnwrap(CGImageSourceCreateWithData(data as CFData, nil))
            let cgImage = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
            let properties = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])

            XCTAssertEqual(CGSize(width: cgImage.width, height: cgImage.height), spec.primaryPixelSize, spec.id)
            XCTAssertTrue([.none, .noneSkipLast, .noneSkipFirst].contains(cgImage.alphaInfo), "\(spec.id) has alpha")
            XCTAssertEqual(properties[kCGImagePropertyProfileName] as? String, "sRGB IEC61966-2.1", spec.id)
            XCTAssertNil(properties[kCGImagePropertyTIFFDictionary], "\(spec.id) carries TIFF metadata")
            XCTAssertNil(properties[kCGImagePropertyGPSDictionary], "\(spec.id) carries GPS metadata")
        }
    }
}
