import SwiftUI
@testable import ScreenshotGenerator
import XCTest

final class ScreenshotLocaleCatalogTests: XCTestCase {
    @MainActor
    func testLocaleCatalogPassesLocaleAsContext() async {
        var preparedLocale: String?
        let catalog = ScreenshotCatalog(
            locales: ["de"],
            environment: ScreenshotEnvironment(prepare: { preparedLocale = $0 }),
            screens: [
                ScreenshotScreen.locale("Home") { locale in
                    Text(locale)
                },
            ]
        )

        let context = await catalog.prepare("de")
        XCTAssertEqual(context, "de")
        XCTAssertEqual(preparedLocale, "de")
        XCTAssertEqual(catalog.screens.count, 1)
        XCTAssertEqual(catalog.screens[0].id, "Home")
    }
}
