import Foundation
import SwiftUI
import UIKit

public struct ScreenshotGenerationOptions: Sendable {
    public let onlyMissing: Bool
    public let validateAfterWrite: Bool

    public init(onlyMissing: Bool = true, validateAfterWrite: Bool = true) {
        self.onlyMissing = onlyMissing
        self.validateAfterWrite = validateAfterWrite
    }

    public static let incremental = ScreenshotGenerationOptions()
    public static let replaceAll = ScreenshotGenerationOptions(onlyMissing: false)
}

public struct ScreenshotGenerationResult: Sendable {
    public let generatedCount: Int
    public let skippedCount: Int
    public let validationIssues: [ScreenshotValidationIssue]

    public var isValid: Bool {
        validationIssues.isEmpty
    }
}

/// Orchestrates App Store screenshot generation for any app catalog.
@MainActor
public enum ScreenshotGenerator {
    @discardableResult
    public static func generateAll<Context>(
        catalog: ScreenshotCatalog<Context>,
        outputDirectory: URL,
        options: ScreenshotGenerationOptions = .incremental
    ) async -> ScreenshotGenerationResult {
        await catalog.globalSetup()

        var generatedCount = 0
        var skippedCount = 0
        var validationIssues: [ScreenshotValidationIssue] = []

        for locale in catalog.locales {
            let context = await catalog.prepare(locale)

            for device in catalog.devices {
                let folder = outputDirectory.appendingPathComponent(device.relativeFolderPath)
                try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

                for screen in catalog.screens {
                    if let supported = screen.devices, !supported.contains(device.family) {
                        continue
                    }

                    for variant in screen.variants {
                        let fileName = resolveFileName(
                            screen: screen,
                            variant: variant,
                            locale: locale,
                            device: device,
                            catalog: catalog
                        )
                        let fileURL = folder.appendingPathComponent(fileName)

                        if options.onlyMissing, FileManager.default.fileExists(atPath: fileURL.path) {
                            if options.validateAfterWrite {
                                validationIssues.append(contentsOf: ScreenshotValidator.validateImage(at: fileURL, spec: device))
                            }
                            skippedCount += 1
                            print("Skipped (exists): \(fileName)")
                            continue
                        }

                        let renderOptions = ScreenshotRenderOptions(
                            backgroundColor: variant.colorScheme == .light ? .white : .black,
                            colorScheme: variant.colorScheme,
                            layoutDelayMilliseconds: catalog.layoutDelayMilliseconds
                        )

                        let view = variant.view(context)
                        let image = await renderScreenshot(
                            view: view,
                            size: device.pointSize,
                            scale: device.scale,
                            options: renderOptions
                        )

                        if let renderIssue = ScreenshotValidator.validateRenderedImage(image, spec: device) {
                            validationIssues.append(renderIssue)
                            print("VALIDATION FAILED (render): \(fileName) — \(renderIssue.message)")
                            continue
                        }

                        guard let data = appStoreImageData(from: image, format: catalog.exportFormat) else {
                            validationIssues.append(
                                ScreenshotValidationIssue(
                                    filePath: fileURL.path,
                                    message: "Failed to encode \(catalog.exportFormat.fileExtension.uppercased())."
                                )
                            )
                            continue
                        }

                        do {
                            try data.write(to: fileURL, options: .atomic)
                        } catch {
                            validationIssues.append(
                                ScreenshotValidationIssue(
                                    filePath: fileURL.path,
                                    message: "Write failed: \(error.localizedDescription)"
                                )
                            )
                            continue
                        }

                        if options.validateAfterWrite {
                            validationIssues.append(contentsOf: ScreenshotValidator.validateImage(at: fileURL, spec: device))
                        }

                        generatedCount += 1
                        let kilobytes = data.count / 1024
                        print("Generated: \(fileURL.path) (\(Int(device.primaryPixelSize.width))×\(Int(device.primaryPixelSize.height)), \(kilobytes) KB)")
                    }
                }
            }

            await catalog.teardown(locale)
        }

        if validationIssues.isEmpty {
            print("Screenshot validation: all files passed ASC checks.")
        } else {
            print("Screenshot validation: \(validationIssues.count) issue(s):")
            for issue in validationIssues {
                print("  • \(issue.filePath): \(issue.message)")
            }
        }

        return ScreenshotGenerationResult(
            generatedCount: generatedCount,
            skippedCount: skippedCount,
            validationIssues: validationIssues
        )
    }

    private static func resolveFileName<Context>(
        screen: ScreenshotScreenDefinition<Context>,
        variant: ScreenshotVariant<Context>,
        locale: String,
        device: ScreenshotDeviceSpec,
        catalog: ScreenshotCatalog<Context>
    ) -> String {
        let request = ScreenshotFileNameRequest(
            screenID: screen.id,
            variantID: variant.id,
            locale: locale,
            device: device
        )

        if let custom = screen.fileName {
            return custom(request)
        }
        return catalog.defaultFileName(request)
    }
}
