import SwiftUI

struct TimelineView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            Group {
                if store.cases.isEmpty {
                    EmptyStateView(
                        title: "No cases yet",
                        message: "Your operative timeline will appear here as you log cases.",
                        systemImage: "timeline.selection"
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(grouped, id: \.key) { group in
                                Section {
                                    ForEach(Array(group.cases.enumerated()), id: \.element.id) { index, item in
                                        NavigationLink(value: item.id) {
                                            TimelineRow(
                                                item: item,
                                                isFirst: index == 0,
                                                isLast: index == group.cases.count - 1
                                            )
                                        }
                                        .buttonStyle(.plain)
                                        .contextMenu {
                                            Button("Duplicate", systemImage: "plus.square.on.square") {
                                                Task { await store.duplicate(item) }
                                            }
                                            Button(item.isStarred ? "Unstar" : "Star", systemImage: "star") {
                                                Task {
                                                    var updated = item
                                                    updated.isStarred.toggle()
                                                    await store.save(updated)
                                                }
                                            }
                                            Button("Delete", systemImage: "trash", role: .destructive) {
                                                Task { await store.delete(id: item.id) }
                                            }
                                        }
                                    }
                                } header: {
                                    Text(group.key)
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, OperomeTheme.screenPadding)
                                        .padding(.top, 14)
                                        .padding(.bottom, 6)
                                }
                            }
                        }
                        .padding(.bottom, 16)
                    }
                    .operomeScrollSurface()
                }
            }
            .operomeNavigationChrome()
            .navigationTitle("Timeline")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: UUID.self) { id in
                CaseDetailView(caseID: id)
            }
        }
        .operomeScreenBackground()
    }

    private var grouped: [(key: String, cases: [SurgicalCaseDTO])] {
        let formatter = DateFormatting.monthYear
        let dict = Dictionary(grouping: store.cases) { formatter.string(from: $0.date) }
        return dict.keys
            .sorted { lhs, rhs in
                guard let l = dict[lhs]?.first?.date, let r = dict[rhs]?.first?.date else { return lhs > rhs }
                return l > r
            }
            .map { key in
                (key, (dict[key] ?? []).sorted { $0.date > $1.date })
            }
    }
}

struct TimelineRow: View {
    let item: SurgicalCaseDTO
    var isFirst: Bool
    var isLast: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Circle()
                    .fill(item.specialty.tint)
                    .frame(width: 12, height: 12)
                    .padding(.top, 18)
                Rectangle()
                    .fill(item.specialty.tint.opacity(isLast ? 0 : 0.35))
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
            }
            .frame(width: 12)

            GlassCard(padding: 10) {
                CaseRowView(item: item)
            }
        }
        .padding(.horizontal, OperomeTheme.screenPadding)
        .padding(.bottom, isLast ? 6 : 0)
    }
}
