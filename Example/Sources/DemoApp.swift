import ScreenshotGenerator
import SwiftUI

@main
struct DemoApp: App {
    var body: some Scene {
        WindowGroup {
            ScreenshotApp.root(
                catalog: DemoScreenshots.catalog,
                defaultOutputDirectory: URL.documentsDirectory.appendingPathComponent("StoreImages")
            ) {
                HomeView(locale: Locale.current.language.languageCode?.identifier ?? "en")
            }
        }
    }
}
