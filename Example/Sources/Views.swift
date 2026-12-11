import SwiftUI

/// Tiny in-code string table so the demo needs no .strings files.
enum Strings {
    private static let table: [String: [String: String]] = [
        "en": ["title": "Plan your week", "subtitle": "Everything in one place", "list": "Today", "items": "Groceries,Gym,Call mom,Read"],
        "de": ["title": "Plane deine Woche", "subtitle": "Alles an einem Ort", "list": "Heute", "items": "Einkaufen,Sport,Mama anrufen,Lesen"],
        "fr": ["title": "Planifie ta semaine", "subtitle": "Tout au même endroit", "list": "Aujourd'hui", "items": "Courses,Sport,Appeler maman,Lire"],
    ]

    static func text(_ key: String, _ locale: String) -> String {
        table[locale]?[key] ?? table["en"]?[key] ?? key
    }
}

struct HomeView: View {
    let locale: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar")
                .font(.system(size: 96))
                .foregroundStyle(.tint)
            Text(Strings.text("title", locale))
                .font(.largeTitle.bold())
            Text(Strings.text("subtitle", locale))
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

struct ListView: View {
    let locale: String

    var body: some View {
        NavigationStack {
            List(Strings.text("items", locale).split(separator: ",").map(String.init), id: \.self) { item in
                Label(item, systemImage: "checkmark.circle")
            }
            .navigationTitle(Strings.text("list", locale))
        }
    }
}
