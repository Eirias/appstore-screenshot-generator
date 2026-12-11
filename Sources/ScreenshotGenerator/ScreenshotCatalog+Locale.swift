import Foundation

public extension ScreenshotCatalog where Context == String {
    /// Simple setup: environment hooks + screens that only need the locale string.
    ///
    /// ```swift
    /// static let catalog = ScreenshotCatalog(
    ///     locales: ["de", "en"],
    ///     environment: AppScreenshotSetup.environment,
    ///     screens: [
    ///         ScreenshotScreen.locale("Home") { _ in HomeView() },
    ///         ScreenshotScreen.locale("Library") { locale in LibraryView(locale: locale) },
    ///     ]
    /// )
    /// ```
    init(
        locales: [String],
        devices: [ScreenshotDeviceSpec] = ScreenshotDeviceSpec.appStoreDefaults,
        environment: ScreenshotEnvironment = ScreenshotEnvironment(),
        screens: [ScreenshotScreenDefinition<String>],
        layoutDelayMilliseconds: UInt64 = 800,
        exportFormat: ScreenshotExportFormat = .default,
        defaultFileName: ((ScreenshotFileNameRequest) -> String)? = nil
    ) {
        self.init(
            locales: locales,
            devices: devices,
            screens: screens,
            layoutDelayMilliseconds: layoutDelayMilliseconds,
            exportFormat: exportFormat,
            defaultFileName: defaultFileName,
            prepare: { locale in
                await environment.prepare(locale)
                return locale
            },
            teardown: environment.teardown,
            globalSetup: environment.globalSetup
        )
    }
}

/// Advanced: separate environment side effects from a custom context value.
public func makeContextualScreenshotCatalog<Context>(
    locales: [String],
    devices: [ScreenshotDeviceSpec] = ScreenshotDeviceSpec.appStoreDefaults,
    environment: ScreenshotEnvironment = ScreenshotEnvironment(),
    makeContext: @escaping @MainActor (String) async -> Context,
    screens: [ScreenshotScreenDefinition<Context>],
    layoutDelayMilliseconds: UInt64 = 800,
    exportFormat: ScreenshotExportFormat = .default,
    defaultFileName: ((ScreenshotFileNameRequest) -> String)? = nil
) -> ScreenshotCatalog<Context> {
    ScreenshotCatalog(
        locales: locales,
        devices: devices,
        screens: screens,
        layoutDelayMilliseconds: layoutDelayMilliseconds,
        exportFormat: exportFormat,
        defaultFileName: defaultFileName,
        prepare: { locale in
            await environment.prepare(locale)
            return await makeContext(locale)
        },
        teardown: environment.teardown,
        globalSetup: environment.globalSetup
    )
}
