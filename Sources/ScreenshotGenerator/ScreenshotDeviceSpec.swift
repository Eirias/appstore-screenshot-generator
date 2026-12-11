import CoreGraphics
import Foundation

public enum ScreenshotDeviceFamily: String, Sendable, CaseIterable {
    case iPhone
    case iPad
    case watch
}

/// App Store Connect screenshot slot — sizes from Apple's screenshot specifications.
/// https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications
public struct ScreenshotDeviceSpec: Sendable, Identifiable {
    public let id: String
    public let displayName: String
    public let family: ScreenshotDeviceFamily
    public let pointSize: CGSize
    public let scale: CGFloat
    public let relativeFolderPath: String
    public let nameSuffix: String
    /// Accepted portrait pixel sizes for this ASC display slot.
    public let acceptedPixelSizes: [CGSize]

    public var primaryPixelSize: CGSize {
        CGSize(
            width: pointSize.width * scale,
            height: pointSize.height * scale
        )
    }

    public init(
        id: String,
        displayName: String,
        family: ScreenshotDeviceFamily,
        pointSize: CGSize,
        scale: CGFloat,
        relativeFolderPath: String,
        nameSuffix: String = "",
        acceptedPixelSizes: [CGSize]
    ) {
        self.id = id
        self.displayName = displayName
        self.family = family
        self.pointSize = pointSize
        self.scale = scale
        self.relativeFolderPath = relativeFolderPath
        self.nameSuffix = nameSuffix
        self.acceptedPixelSizes = acceptedPixelSizes
    }

    // MARK: - Standard point sizes (@3x iPhone, @2x iPad)

    public static let iPhone63PointSize = CGSize(width: 402, height: 874)
    public static let iPhoneDuoFoldedPointSize = CGSize(width: 466, height: 678)
    public static let iPhoneDuoUnfoldedPointSize = CGSize(width: 669, height: 951)
    public static let iPad13LandscapePointSize = CGSize(width: 1376, height: 1032)
    public static let watchPointSize = CGSize(width: 211, height: 257)

    /// Default ASC device set. Each slot emits the largest size ASC accepts for its class
    /// (sizes from the ASC upload UI); `acceptedPixelSizes` lists every size ASC takes.
    public static let appStoreDefaults: [ScreenshotDeviceSpec] = [
        ScreenshotDeviceSpec(
            id: "iphone-6.3",
            displayName: "iPhone 6.3\"",
            family: .iPhone,
            pointSize: iPhone63PointSize,
            scale: 3,
            relativeFolderPath: "iPhone/6.3",
            acceptedPixelSizes: [
                CGSize(width: 1206, height: 2622),
                CGSize(width: 1179, height: 2556),
                CGSize(width: 2622, height: 1206),
                CGSize(width: 2556, height: 1179),
            ]
        ),
        ScreenshotDeviceSpec(
            id: "iphone-duo-folded",
            displayName: "iPhone Duo (folded)",
            family: .iPhone,
            pointSize: iPhoneDuoFoldedPointSize,
            scale: 3,
            relativeFolderPath: "iPhone/Duo-folded",
            acceptedPixelSizes: [
                CGSize(width: 1398, height: 2034),
                CGSize(width: 2034, height: 1398),
            ]
        ),
        ScreenshotDeviceSpec(
            id: "iphone-duo-unfolded",
            displayName: "iPhone Duo (unfolded)",
            family: .iPhone,
            pointSize: iPhoneDuoUnfoldedPointSize,
            scale: 3,
            relativeFolderPath: "iPhone/Duo-unfolded",
            acceptedPixelSizes: [
                CGSize(width: 2007, height: 2853),
                CGSize(width: 2853, height: 2007),
            ]
        ),
        ScreenshotDeviceSpec(
            id: "ipad-13",
            displayName: "iPad 13\"",
            family: .iPad,
            pointSize: iPad13LandscapePointSize,
            scale: 2,
            relativeFolderPath: "iPad/13",
            acceptedPixelSizes: [
                CGSize(width: 2732, height: 2048),
                CGSize(width: 2752, height: 2064),
                CGSize(width: 2048, height: 2732),
                CGSize(width: 2064, height: 2752),
            ]
        ),
    ]

    /// Minimal set: primary iPhone 6.3" + iPad 13" only.
    public static let appStoreMinimal: [ScreenshotDeviceSpec] = [
        appStoreDefaults[0],
        appStoreDefaults[3],
    ]

    /// Apple Watch slot (opt-in, not part of `appStoreDefaults`). Emits 422x514, the largest ASC accepts.
    public static let appStoreWatch: [ScreenshotDeviceSpec] = [
        ScreenshotDeviceSpec(
            id: "watch",
            displayName: "Apple Watch",
            family: .watch,
            pointSize: watchPointSize,
            scale: 2,
            relativeFolderPath: "Watch",
            nameSuffix: "_watch",
            acceptedPixelSizes: [
                CGSize(width: 422, height: 514),
                CGSize(width: 410, height: 502),
                CGSize(width: 416, height: 496),
                CGSize(width: 396, height: 484),
                CGSize(width: 368, height: 448),
                CGSize(width: 312, height: 390),
            ]
        ),
    ]
}
