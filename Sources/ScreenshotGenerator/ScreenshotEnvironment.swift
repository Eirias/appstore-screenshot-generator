import Foundation

/// Side effects for screenshot runs — locale override, DI, fonts. Lives in your app, not in the package.
public struct ScreenshotEnvironment: @unchecked Sendable {
    public var prepare: @MainActor (String) async -> Void
    public var teardown: @MainActor (String) async -> Void
    public var globalSetup: @MainActor () async -> Void

    public init(
        prepare: @escaping @MainActor (String) async -> Void = { _ in },
        teardown: @escaping @MainActor (String) async -> Void = { _ in },
        globalSetup: @escaping @MainActor () async -> Void = {}
    ) {
        self.prepare = prepare
        self.teardown = teardown
        self.globalSetup = globalSetup
    }
}
