import CoreGraphics
@testable import ScreenshotGenerator
import XCTest

final class ScreenshotDeviceSpecTests: XCTestCase {
    func testPrimaryPixelSizes() {
        let spec63 = ScreenshotDeviceSpec.appStoreDefaults[0]
        XCTAssertEqual(spec63.primaryPixelSize, CGSize(width: 1206, height: 2622))

        let duoFolded = ScreenshotDeviceSpec.appStoreDefaults[1]
        XCTAssertEqual(duoFolded.primaryPixelSize, CGSize(width: 1398, height: 2034))

        let duoUnfolded = ScreenshotDeviceSpec.appStoreDefaults[2]
        XCTAssertEqual(duoUnfolded.primaryPixelSize, CGSize(width: 2007, height: 2853))

        let speciPad = ScreenshotDeviceSpec.appStoreDefaults[3]
        XCTAssertEqual(speciPad.primaryPixelSize, CGSize(width: 2752, height: 2064))
    }

    func testDefaultFileName() {
        let device = ScreenshotDeviceSpec.appStoreDefaults[0]
        let request = ScreenshotFileNameRequest(
            screenID: "Home",
            variantID: nil,
            locale: "de",
            device: device
        )

        XCTAssertEqual(
            ScreenshotCatalog<Void>.defaultFileName(for: request),
            "Home_de.jpg"
        )
        XCTAssertEqual(
            ScreenshotCatalog<Void>.defaultFileName(for: request, exportFormat: .png),
            "Home_de.png"
        )
    }

    func testDefaultFileNameForIPad() {
        let device = ScreenshotDeviceSpec.appStoreDefaults[3]
        let request = ScreenshotFileNameRequest(
            screenID: "Home",
            variantID: "dark",
            locale: "en",
            device: device
        )

        XCTAssertEqual(
            ScreenshotCatalog<Void>.defaultFileName(for: request),
            "iPad_Home_en_dark.jpg"
        )
    }

    func testLaunchArguments() {
        XCTAssertEqual(
            ScreenshotLaunchArguments.mode(from: ["MyApp"]),
            .inactive
        )
        XCTAssertEqual(
            ScreenshotLaunchArguments.mode(from: ["MyApp", "-GenerateScreenshots"]),
            .generate(replaceExisting: false)
        )
        XCTAssertEqual(
            ScreenshotLaunchArguments.mode(from: ["MyApp", "-GenerateScreenshots", "-ReplaceScreenshots"]),
            .generate(replaceExisting: true)
        )
    }
}
