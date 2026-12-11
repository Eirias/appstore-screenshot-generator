import ScreenshotGenerator
import SwiftUI

/// The app's screenshot catalog: which languages and which screens to render.
@MainActor
enum DemoScreenshots {
    static let catalog = ScreenshotCatalog(
        locales: ["en", "de", "fr"],
        screens: [
            ScreenshotScreen.locale("01-home") { locale in HomeView(locale: locale) },
            ScreenshotScreen.locale("02-list") { locale in ListView(locale: locale) },
        ]
    )
}
