import SwiftUI

/// Ergonomic factories for `ScreenshotScreenDefinition`.
public enum ScreenshotScreen {
    /// Screen that receives the active locale — no custom `Context` struct needed.
    public static func locale(
        _ id: String,
        devices: Set<ScreenshotDeviceFamily>? = nil,
        fileName: ((ScreenshotFileNameRequest) -> String)? = nil,
        @ViewBuilder view: @escaping @MainActor (String) -> some View
    ) -> ScreenshotScreenDefinition<String> {
        ScreenshotScreenDefinition(id: id, fileName: fileName, devices: devices) { locale in
            AnyView(view(locale))
        }
    }

    /// Screen with a custom context type (advanced).
    public static func contextual<Context>(
        _ id: String,
        devices: Set<ScreenshotDeviceFamily>? = nil,
        fileName: ((ScreenshotFileNameRequest) -> String)? = nil,
        @ViewBuilder view: @escaping @MainActor (Context) -> some View
    ) -> ScreenshotScreenDefinition<Context> {
        ScreenshotScreenDefinition(id: id, fileName: fileName, devices: devices) { context in
            AnyView(view(context))
        }
    }
}
