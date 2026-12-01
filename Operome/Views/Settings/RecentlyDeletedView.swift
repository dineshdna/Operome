import SwiftUI

struct RecentlyDeletedView: View {
    @Environment(AppStore.self) private var store
    @State private var showEmptyConfirm = false

    var body: some View {
        Group {
            if store.recentlyDeletedCases.isEmpty {
                EmptyStateView(
                    title: "Trash is empty",
                    message: "Deleted cases stay here for 30 days before being permanently removed.",
                    systemImage: "trash"
                )
            } else {
                List {
                    Section {
                        ForEach(store.recentlyDeletedCases) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.caseDTO.displayTitle)
                                    .font(.headline)
                                if !entry.caseDTO.diagnosis.isEmpty {
                                    Text(entry.caseDTO.diagnosis)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Text("Deleted \(DateFormatting.medium.string(from: entry.deletedAt)) · \(daysRemaining(from: entry.deletedAt))d left")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button("Restore") {
                                    Task { await store.restoreDeletedCase(id: entry.id) }
                                }
                                .tint(.green)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button("Delete Forever", role: .destructive) {
                                    store.purgeDeletedCase(id: entry.id)
                                }
                            }
                        }
                    } footer: {
                        Text("Swipe right to restore a case, or swipe left to permanently delete it.")
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Recently Deleted")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !store.recentlyDeletedCases.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Empty", role: .destructive) {
                        showEmptyConfirm = true
                    }
                }
            }
        }
        .confirmationDialog("Permanently delete all \(store.recentlyDeletedCases.count) cases?", isPresented: $showEmptyConfirm, titleVisibility: .visible) {
            Button("Delete All Forever", role: .destructive) {
                store.emptyRecentlyDeleted()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func daysRemaining(from deletedAt: Date) -> Int {
        let elapsed = Calendar.current.dateComponents([.day], from: deletedAt, to: .now).day ?? 0
        return max(0, 30 - elapsed)
    }
}
