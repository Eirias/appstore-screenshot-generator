import SwiftUI

/// Drop-in SwiftUI view shown when the app launches with `-GenerateScreenshots`.
public struct ScreenshotRunnerView<Context>: View {
    private let catalog: ScreenshotCatalog<Context>
    private let outputDirectory: URL
    private let replaceExisting: Bool

    @State private var status = "Generating screenshots…"

    public init(
        catalog: ScreenshotCatalog<Context>,
        outputDirectory: URL,
        replaceExisting: Bool = false
    ) {
        self.catalog = catalog
        self.outputDirectory = outputDirectory
        self.replaceExisting = replaceExisting
    }

    public var body: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text(status)
                .font(.headline)
                .multilineTextAlignment(.center)
                .padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .foregroundStyle(.white)
        .task {
            let result = await ScreenshotGenerator.generateAll(
                catalog: catalog,
                outputDirectory: outputDirectory,
                options: replaceExisting ? .replaceAll : .incremental
            )

            if result.isValid {
                status = "Done — \(result.generatedCount) generated, \(result.skippedCount) skipped."
            } else {
                status = "Done with \(result.validationIssues.count) validation issue(s)."
            }
        }
    }
}
