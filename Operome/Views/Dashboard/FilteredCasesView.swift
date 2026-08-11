import SwiftUI

struct FilteredCasesView: View {
    @Environment(AppStore.self) private var store
    let filter: DashboardFilter

    private var items: [SurgicalCaseDTO] {
        filter.apply(to: store.cases)
    }

    var body: some View {
        Group {
            if items.isEmpty {
                EmptyStateView(
                    title: "No cases",
                    message: "No logged cases match this dashboard filter yet.",
                    systemImage: "tray"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(items) { item in
                    NavigationLink(value: item.id) {
                        CaseRowView(item: item)
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
                .listStyle(.plain)
                .operomeScrollSurface()
            }
        }
        .operomeNavigationChrome()
        .navigationTitle(filter.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: UUID.self) { id in
            CaseDetailView(caseID: id)
        }
        .safeAreaInset(edge: .bottom) {
            if let subtitle = filter.subtitle, !items.isEmpty {
                Text("\(items.count) case\(items.count == 1 ? "" : "s") · \(subtitle)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial)
            }
        }
    }
}
