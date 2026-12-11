import SwiftUI

/// Request passed to custom file-name builders.
public struct ScreenshotFileNameRequest: Sendable {
    public let screenID: String
    public let variantID: String?
    public let locale: String
    public let device: ScreenshotDeviceSpec

    public init(screenID: String, variantID: String?, locale: String, device: ScreenshotDeviceSpec) {
        self.screenID = screenID
        self.variantID = variantID
        self.locale = locale
        self.device = device
    }
}

/// One visual variant of a screen (e.g. light/dark, filled/empty state).
public struct ScreenshotVariant<Context> {
    public let id: String?
    public let colorScheme: ColorScheme?
    public let view: @MainActor (Context) -> AnyView

    public init(
        id: String? = nil,
        colorScheme: ColorScheme? = nil,
        view: @escaping @MainActor (Context) -> AnyView
    ) {
        self.id = id
        self.colorScheme = colorScheme
        self.view = view
    }
}

/// Describes one App Store screenshot slot your app exposes.
public struct ScreenshotScreenDefinition<Context> {
    public let id: String
    public let fileName: ((ScreenshotFileNameRequest) -> String)?
    public let devices: Set<ScreenshotDeviceFamily>?
    public let variants: [ScreenshotVariant<Context>]

    public init(
        id: String,
        fileName: ((ScreenshotFileNameRequest) -> String)? = nil,
        devices: Set<ScreenshotDeviceFamily>? = nil,
        variants: [ScreenshotVariant<Context>]
    ) {
        self.id = id
        self.fileName = fileName
        self.devices = devices
        self.variants = variants
    }

    /// Convenience for a single default variant.
    public init(
        id: String,
        fileName: ((ScreenshotFileNameRequest) -> String)? = nil,
        devices: Set<ScreenshotDeviceFamily>? = nil,
        view: @escaping @MainActor (Context) -> AnyView
    ) {
        self.init(
            id: id,
            fileName: fileName,
            devices: devices,
            variants: [ScreenshotVariant(view: view)]
        )
    }
}

/// App-specific screenshot configuration.
///
/// The package only orchestrates rendering. Your app owns all domain code via
/// `ScreenshotEnvironment` and screen builders. See `Docs/IntegrationExample.swift`.
///
/// Simple path (`Context == String`): use the locale convenience initializer in
/// `ScreenshotCatalog+Locale.swift` with `ScreenshotScreen.locale`.
///
/// Advanced path: generic `prepare` returns a custom `Context` from your app.
public struct ScreenshotCatalog<Context> {
    public let locales: [String]
    public let devices: [ScreenshotDeviceSpec]
    public let screens: [ScreenshotScreenDefinition<Context>]
    public let layoutDelayMilliseconds: UInt64
    public let exportFormat: ScreenshotExportFormat
    public let defaultFileName: (ScreenshotFileNameRequest) -> String
    public let prepare: @MainActor (String) async -> Context
    public let teardown: @MainActor (String) async -> Void
    public let globalSetup: @MainActor () async -> Void

    public init(
        locales: [String],
        devices: [ScreenshotDeviceSpec] = ScreenshotDeviceSpec.appStoreDefaults,
        screens: [ScreenshotScreenDefinition<Context>],
        layoutDelayMilliseconds: UInt64 = 800,
        exportFormat: ScreenshotExportFormat = .default,
        defaultFileName: ((ScreenshotFileNameRequest) -> String)? = nil,
        prepare: @escaping @MainActor (String) async -> Context,
        teardown: @escaping @MainActor (String) async -> Void = { _ in },
        globalSetup: @escaping @MainActor () async -> Void = {}
    ) {
        self.locales = locales
        self.devices = devices
        self.screens = screens
        self.layoutDelayMilliseconds = layoutDelayMilliseconds
        self.exportFormat = exportFormat
        self.defaultFileName = defaultFileName ?? { request in
            ScreenshotCatalog.defaultFileName(for: request, exportFormat: exportFormat)
        }
        self.prepare = prepare
        self.teardown = teardown
        self.globalSetup = globalSetup
    }

    public static func defaultFileName(
        for request: ScreenshotFileNameRequest,
        exportFormat: ScreenshotExportFormat = .default
    ) -> String {
        let variantSuffix = request.variantID.map { "_\($0)" } ?? ""
        let screenName: String
        if request.device.family == .iPad {
            screenName = "iPad_\(request.screenID)"
        } else {
            screenName = request.screenID
        }
        return "\(screenName)_\(request.locale)\(variantSuffix)\(request.device.nameSuffix).\(exportFormat.fileExtension)"
    }
}
