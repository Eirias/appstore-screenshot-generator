import SwiftUI
import UIKit
import UniformTypeIdentifiers

public struct ScreenshotRenderOptions: Sendable {
    public let backgroundColor: UIColor
    public let colorScheme: ColorScheme?
    public let layoutDelayMilliseconds: UInt64

    public init(
        backgroundColor: UIColor = .black,
        colorScheme: ColorScheme? = nil,
        layoutDelayMilliseconds: UInt64 = 800
    ) {
        self.backgroundColor = backgroundColor
        self.colorScheme = colorScheme
        self.layoutDelayMilliseconds = layoutDelayMilliseconds
    }

    public static let dark = ScreenshotRenderOptions()
    public static let light = ScreenshotRenderOptions(backgroundColor: .white, colorScheme: .light)
}

/// Renders a SwiftUI view to a UIImage using a UIHostingController attached to a real UIWindow.
@MainActor
public func renderScreenshot(
    view: some View,
    size: CGSize,
    scale: CGFloat = 3.0,
    options: ScreenshotRenderOptions = .dark
) async -> UIImage {
    var content = AnyView(
        view.frame(width: size.width, height: size.height)
    )

    if let colorScheme = options.colorScheme {
        content = AnyView(content.environment(\.colorScheme, colorScheme))
    }

    let hostingController = UIHostingController(rootView: content)
    hostingController.view.frame = CGRect(origin: .zero, size: size)
    hostingController.view.backgroundColor = options.backgroundColor
    hostingController.view.isOpaque = true
    hostingController._disableSafeArea = true

    if let colorScheme = options.colorScheme {
        hostingController.overrideUserInterfaceStyle = colorScheme == .dark ? .dark : .light
    }

    let window: UIWindow
    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
        window = UIWindow(windowScene: windowScene)
    } else {
        window = UIWindow(frame: CGRect(origin: .zero, size: size))
    }
    window.rootViewController = hostingController
    window.frame = CGRect(origin: .zero, size: size)
    window.backgroundColor = options.backgroundColor
    if let colorScheme = options.colorScheme {
        window.overrideUserInterfaceStyle = colorScheme == .dark ? .dark : .light
    }
    window.makeKeyAndVisible()

    hostingController.view.setNeedsLayout()
    hostingController.view.layoutIfNeeded()

    try? await Task.sleep(for: .milliseconds(options.layoutDelayMilliseconds))
    hostingController.view.setNeedsLayout()
    hostingController.view.layoutIfNeeded()

    let format = UIGraphicsImageRendererFormat()
    format.scale = scale
    format.opaque = true
    let renderer = UIGraphicsImageRenderer(size: size, format: format)
    let image = renderer.image { context in
        options.backgroundColor.setFill()
        context.fill(CGRect(origin: .zero, size: size))
        hostingController.view.layer.render(in: context.cgContext)
    }

    window.isHidden = true
    window.rootViewController = nil

    return image
}

/// Flattens to opaque sRGB — required before any App Store export format.
@MainActor
public func opaqueCGImage(from image: UIImage) -> CGImage? {
    guard let source = image.cgImage else { return nil }

    let width = source.width
    let height = source.height
    guard width > 0, height > 0 else { return nil }

    guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }

    let bitmapInfo = CGBitmapInfo.byteOrder32Big.union(
        CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue)
    )

    guard let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: bitmapInfo.rawValue
    ) else { return nil }

    context.setFillColor(UIColor.black.cgColor)
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))

    return context.makeImage()
}

/// Encodes a screenshot for App Store Connect (opaque, correct pixel dimensions).
@MainActor
public func appStoreImageData(
    from image: UIImage,
    format: ScreenshotExportFormat = .default
) -> Data? {
    guard let rgbImage = opaqueCGImage(from: image) else { return nil }

    let data = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(
        data,
        format.uniformTypeIdentifier as CFString,
        1,
        nil
    ) else { return nil }

    let options: [CFString: Any]
    switch format {
    case .png:
        options = [:]
    case let .jpeg(quality):
        options = [kCGImageDestinationLossyCompressionQuality: quality]
    }

    CGImageDestinationAddImage(destination, rgbImage, options as CFDictionary)
    guard CGImageDestinationFinalize(destination) else { return nil }

    return data as Data
}

/// App Store Connect rejects PNGs with an alpha channel — export flat sRGB RGB only.
@MainActor
public func opaquePNGData(from image: UIImage) -> Data? {
    appStoreImageData(from: image, format: .png)
}
