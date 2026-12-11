import Foundation

public enum ScreenshotLaunchMode: Equatable, Sendable {
    case inactive
    case generate(replaceExisting: Bool)
}

public enum ScreenshotLaunchArguments {
    public static let generateFlag = "-GenerateScreenshots"
    public static let replaceFlag = "-ReplaceScreenshots"
    public static let outputDirectoryEnvironmentKey = "SCREENSHOT_OUTPUT_DIR"

    public static func mode(from arguments: [String] = ProcessInfo.processInfo.arguments) -> ScreenshotLaunchMode {
        guard arguments.contains(generateFlag) else { return .inactive }
        let replaceExisting = arguments.contains(replaceFlag)
        return .generate(replaceExisting: replaceExisting)
    }

    public static var isActive: Bool {
        mode() != .inactive
    }

    public static func outputDirectory(
        default defaultURL: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> URL {
        guard let path = environment[outputDirectoryEnvironmentKey], !path.isEmpty else {
            return defaultURL
        }
        return URL(fileURLWithPath: path, isDirectory: true)
    }
}
