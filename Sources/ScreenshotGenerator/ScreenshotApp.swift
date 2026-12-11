import SwiftUI

/// One-liner app integration — replaces manual `#if DEBUG` + launch-arg branching.
public enum ScreenshotApp {
    @MainActor
    @ViewBuilder
    public static func root<C>(
        catalog: ScreenshotCatalog<C>,
        defaultOutputDirectory: URL,
        @ViewBuilder content: () -> some View
    ) -> some View {
        #if DEBUG
            if case let .generate(replaceExisting) = ScreenshotLaunchArguments.mode() {
                ScreenshotRunnerView(
                    catalog: catalog,
                    outputDirectory: ScreenshotLaunchArguments.outputDirectory(default: defaultOutputDirectory),
                    replaceExisting: replaceExisting
                )
            } else {
                content()
            }
        #else
            content()
        #endif
    }
}
