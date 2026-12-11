# App Store Screenshot Generator

Swift Package that renders **App Store Connect ready** screenshots from your real SwiftUI views: every locale times every device class, from one launch argument.

- **All languages in one run.** List your locales, and the package renders each screen in each language for iPhone, iPad and (opt-in) Apple Watch.
- **No UI tests.** Views are rendered directly, so there are no tap scripts, no flaky waits and no UI test target.
- **Upload ready.** Each slot gets the largest pixel size App Store Connect accepts, opaque sRGB, validated after writing.

The library renders views and writes validated image files. **Your app** supplies locales, environment setup, mocks and screens. Nothing app-specific ships inside this package.

> **Full guide (HTML):** [`Docs/HowToUse.html`](Docs/HowToUse.html)  
> **Copy-paste template:** [`Docs/IntegrationExample.swift`](Docs/IntegrationExample.swift)

## What the package does / does not do

| Package | Your app |
|---------|----------|
| Render SwiftUI → JPEG/PNG | Views to capture |
| ASC pixel sizes & folders | Locales list |
| Opaque export, validation | `ScreenshotEnvironment` (locale, store, fonts) |
| `-GenerateScreenshots` launch | Mock / preview data |
| `ScreenshotApp.root` helper | Screen list |

## Try the demo

`Example/` holds a tiny app (3 languages, 2 screens) wired to the package:

```bash
cd Example && xcodegen generate
xcodebuild build -project ScreenshotDemo.xcodeproj -scheme ScreenshotDemo \
  -destination "platform=iOS Simulator,name=iPhone 17" -derivedDataPath build
cd .. && Scripts/generate-screenshots.sh --bundle-id com.example.ScreenshotDemo \
  --app Example/build/Build/Products/Debug-iphonesimulator/ScreenshotDemo.app \
  --device "iPhone 17" --out StoreImages --replace
```

That renders 24 upload ready images (3 locales x 2 screens x 4 device classes) in about 20 seconds.

## Requirements

- iOS 17+, Swift 6, Simulator with `UIWindowScene`

## Installation

In Xcode: File > Add Package Dependencies, then enter `https://github.com/Eirias/appstore-screenshot-generator.git`. Or in `Package.swift`:

```swift
.package(url: "https://github.com/Eirias/appstore-screenshot-generator.git", from: "0.1.0")
// target dependency: "ScreenshotGenerator"
```

The generator only runs in DEBUG builds. Apps that want it out of the shipping binary entirely can link it from a separate screenshot target.

## Integration (3 files in your app)

### 1. Environment: side effects only

```swift
@MainActor
enum AppScreenshotSetup {
    static let environment = ScreenshotEnvironment(
        prepare: { locale in
            LocalizationService.shared.setLocale(locale)
            AppStore.shared.enterScreenshotMode(locale: locale)
        },
        teardown: { _ in
            LocalizationService.shared.resetLocale()
            AppStore.shared.exitScreenshotMode()
        },
        globalSetup: {
            AppFonts.register()
        }
    )
}
```

### 2. Catalog: locales and screens

```swift
@MainActor
enum AppScreenshots {
    static let catalog = ScreenshotCatalog(
        locales: ["de", "en", "fr"],
        environment: AppScreenshotSetup.environment,
        screens: [
            ScreenshotScreen.locale("Home") { _ in HomeView() },
            ScreenshotScreen.locale("Library") { locale in
                LibraryView(items: PreviewFixtures.items(for: locale))
            },
        ]
    )
}
```

### 3. App entry

```swift
ScreenshotApp.root(
    catalog: AppScreenshots.catalog,
    defaultOutputDirectory: URL(fileURLWithPath: "/path/to/StoreImages")
) {
    RootView()
}
```

## Generate

From the command line (build a Debug `.app` first, with Xcode, `xcodebuild` or XcodeBuildMCP):

```bash
Scripts/generate-screenshots.sh --bundle-id com.example.MyApp \
  --app path/to/MyApp.app --device "iPhone 17" --out StoreImages --replace
```

The script installs and launches the app, waits until the generator reports completion, stops the app and runs `verify-store-images.sh`. Exit code 0 means every file is ready for upload. `--help` lists all options.

Or by hand:

```bash
xcrun simctl launch <SIMULATOR_ID> com.example.MyApp -GenerateScreenshots
xcrun simctl launch <SIMULATOR_ID> com.example.MyApp -GenerateScreenshots -ReplaceScreenshots
```

Env: `SCREENSHOT_OUTPUT_DIR=/path/to/StoreImages`

## Export format (file size)

Default: **JPEG quality 0.85** (ASC-accepted, opaque sRGB, no extra metadata, much smaller git footprint).

```swift
ScreenshotCatalog(
    locales: ["de", "en"],
    exportFormat: .jpeg(quality: 0.85),  // default
    …
)

// Lossless PNG:
exportFormat: .png
```

## Advanced: custom session object

Only when screens need more than a locale string:

```swift
makeContextualScreenshotCatalog(
    locales: ["de", "en"],
    environment: AppScreenshotSetup.environment,
    makeContext: { PreviewFixtures.makeSession(locale: $0) },
    screens: [
        ScreenshotScreen.contextual("Checkout") { session in
            CheckoutView(user: session.user)
        },
    ]
)
```

## Output layout

```
StoreImages/
├── iPhone/6.3/           ← upload to ASC "6.3\" Display" (1206×2622)
├── iPhone/Duo-folded/    ← 1398×2034 (outer display)
├── iPhone/Duo-unfolded/  ← 2007×2853 (inner display)
├── iPad/13/              ← 2752×2064 (landscape)
└── Watch/                ← 422×514, opt-in: devices: appStoreDefaults + appStoreWatch
```

Every slot emits the largest size ASC accepts for its class; `ScreenshotASCSizeTests` pins this.

Verify: `./Scripts/verify-store-images.sh /path/to/StoreImages`

## API

| Type | Role |
|------|------|
| `ScreenshotEnvironment` | `prepare` / `teardown` / `globalSetup` hooks |
| `ScreenshotCatalog` | Locales, devices, screens, export format |
| `ScreenshotScreen.locale` | Screen builder with locale |
| `ScreenshotScreen.contextual` | Screen builder with custom context |
| `ScreenshotApp.root` | DEBUG launch-arg branching |
| `ScreenshotGenerator` | Programmatic generation |
| `ScreenshotDeviceSpec` | ASC sizes |
| `ScreenshotExportFormat` | `.jpeg` (default) or `.png` |

## License

MIT, see [LICENSE](LICENSE).
