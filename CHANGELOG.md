# Changelog

## 0.1.0 (2026-12-11)

First public release.

- Render App Store Connect screenshots from real SwiftUI views, one launch argument, no UI tests.
- Every locale of the catalog times every device class (iPhone 6.3", iPhone Duo folded and unfolded, iPad 13", opt-in Apple Watch).
- Each slot emits the largest pixel size App Store Connect accepts; files are opaque sRGB JPEG (default) or PNG and validated after writing.
- `Scripts/generate-screenshots.sh`: install, launch, wait for completion and verify from the command line.
- `Scripts/verify-store-images.sh`: check pixel size, alpha and color space of an output folder.
