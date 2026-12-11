// IntegrationExample.swift
//
// Copy this pattern into your app target. This file is documentation only —
// it is NOT part of the ScreenshotGenerator library and does not compile here.
//
// Replace:
//   - MyApp              → your app name
//   - AppScreenshotSetup → your environment helper
//   - PreviewFixtures    → your screenshot mock data
//   - HomeView, etc.     → your SwiftUI views

import ScreenshotGenerator
import SwiftUI

// MARK: - 1. Environment (side effects: locale, DI, fonts)

@MainActor
enum AppScreenshotSetup {
    static let environment = ScreenshotEnvironment(
        prepare: { locale in
            // e.g. set locale override, seed in-memory store, disable network
            LocalizationService.shared.setLocale(locale)
            AppStore.shared.enterScreenshotMode(locale: locale)
        },
        teardown: { _ in
            LocalizationService.shared.resetLocale()
            AppStore.shared.exitScreenshotMode()
        },
        globalSetup: {
            AppFonts.register()
            AppAppearance.configure()
        }
    )
}

// MARK: - 2. Catalog (screens + locales)

@MainActor
enum AppScreenshots {
    static let catalog = ScreenshotCatalog(
        locales: ["de", "en", "fr"],
        environment: AppScreenshotSetup.environment,
        screens: [
            ScreenshotScreen.locale("Home") { _ in
                HomeView()
            },
            ScreenshotScreen.locale("Library") { locale in
                LibraryView(items: PreviewFixtures.libraryItems(locale: locale))
            },
            ScreenshotScreen.locale("Settings") { _ in
                SettingsView()
            },
        ]
    )
}

// MARK: - 3. App entry

@main
struct MyApp: App {
    private let storeImagesURL = URL(fileURLWithPath: "/path/to/StoreImages")

    var body: some Scene {
        WindowGroup {
            ScreenshotApp.root(
                catalog: AppScreenshots.catalog,
                defaultOutputDirectory: storeImagesURL
            ) {
                RootView()
            }
        }
    }
}

// MARK: - 4. Optional: custom context (only if locale alone is not enough)

enum PreviewFixtures {
    struct Session {
        let locale: String
        let user: User
        let items: [Item]
    }

    static func makeSession(locale: String) -> Session {
        Session(
            locale: locale,
            user: User.preview,
            items: libraryItems(locale: locale)
        )
    }

    static func libraryItems(locale _: String) -> [Item] {
        []
    }
}

@MainActor
enum AppScreenshotsAdvanced {
    static let catalog = makeContextualScreenshotCatalog(
        locales: ["de", "en"],
        environment: AppScreenshotSetup.environment,
        makeContext: { PreviewFixtures.makeSession(locale: $0) },
        screens: [
            ScreenshotScreen.contextual("Checkout") { session in
                CheckoutView(user: session.user)
            },
        ]
    )
}

// MARK: - Placeholder types (your app defines these)

enum LocalizationService {
    static let shared = LocalizationService()
    func setLocale(_: String) {}
    func resetLocale() {}
}

enum AppStore {
    static let shared = AppStore()
    func enterScreenshotMode(locale _: String) {}
    func exitScreenshotMode() {}
}

enum AppFonts { static func register() {} }
enum AppAppearance { static func configure() {} }

struct User { static let preview = User() }
struct Item {}
struct HomeView: View { var body: some View {
    EmptyView()
} }
struct LibraryView: View {
    let items: [Item]
    var body: some View {
        EmptyView()
    }
}

struct SettingsView: View { var body: some View {
    EmptyView()
} }
struct CheckoutView: View {
    let user: User
    var body: some View {
        EmptyView()
    }
}

struct RootView: View { var body: some View {
    EmptyView()
} }
