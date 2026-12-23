import MacKitCore
import SwiftUI

struct Sidebar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List(selection: selection) {
            row(.home)

            Section("Apps") {
                row(.discover)
                row(.installed)
            }

            ForEach(TweakCategory.Group.allCases) { group in
                Section(group == .apps ? "App Settings" : group.title) {
                    ForEach(group.categories) { category in
                        row(.category(category))
                    }
                }
            }

            Section {
                row(.history)
            }
        }
        .listStyle(.sidebar)
    }

    /// Nothing is selected while the window shows search results instead of
    /// the page.
    private var selection: Binding<Destination?> {
        Binding {
            model.searchText.trimmingCharacters(in: .whitespaces).isEmpty ? model.destination : nil
        } set: { destination in
            if let destination { model.go(to: destination) }
        }
    }

    private func row(_ destination: Destination) -> some View {
        Label(destination.title, systemImage: destination.symbol)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            // The list says nothing when the selected row is clicked again,
            // which should lead back from a setting to its page.
            .simultaneousGesture(TapGesture().onEnded {
                if model.destination == destination { model.go(to: destination) }
            })
            .badge(count(for: destination))
            .listItemTint(.monochrome)
            .tag(destination)
    }

    /// Updates waiting on Installed, changes waiting for review elsewhere.
    private func count(for destination: Destination) -> Int {
        destination == .installed ? model.store.updateCount : destination.category.map(model.pendingCount(in:)) ?? 0
    }
}

extension Destination {
    var category: TweakCategory? {
        if case .category(let category) = self { category } else { nil }
    }

    var title: String {
        switch self {
        case .home: "Home"
        case .discover: "Discover"
        case .installed: "Installed"
        case .category(let category): category.title
        case .history: "History"
        }
    }

    var symbol: String {
        switch self {
        case .home: "house"
        case .discover: "square.and.arrow.down"
        case .installed: "checkmark.circle"
        case .category(let category): category.symbol
        case .history: "clock.arrow.circlepath"
        }
    }
}
