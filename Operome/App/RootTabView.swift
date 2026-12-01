import SwiftUI
import UIKit

struct RootTabView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var intentCoordinator = OperomeIntentCoordinator.shared

    init() {
        configureTabBarAppearance()
    }

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                splitWorkspaceView
            } else if #available(iOS 18.0, *) {
                modernTabView
            } else {
                compactTabView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .top, spacing: 0) {
            if let message = store.errorMessage {
                OperomeErrorBanner(message: message) {
                    store.clearError()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: store.errorMessage)
        .overlay(alignment: .bottom) {
            if let toast = store.toastMessage {
                OperomeToastBanner(message: toast)
                    .padding(.bottom, 58)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.toastMessage)
        .sheet(item: $intentCoordinator.pendingDraft) { draft in
            CaseEditorView(existing: draft)
        }
    }

    private var splitWorkspaceView: some View {
        @Bindable var store = store
        return NavigationSplitView {
            List(AppTab.allCases, selection: Binding<AppTab?>(
                get: { store.selectedTab },
                set: { if let newTab = $0 { store.selectedTab = newTab } }
            )) { tab in
                Label(tab.title, systemImage: tab.symbol)
                    .tag(tab)
            }
            .navigationTitle("Operome")
        } detail: {
            switch store.selectedTab {
            case .dashboard:
                DashboardView()
            case .timeline:
                TimelineView()
            case .analytics:
                AnalyticsView()
            case .statistics:
                NavigationStack {
                    StatisticsView()
                }
            case .search:
                SearchView()
            }
        }
        .tint(OperomeTheme.accent)
    }

    @available(iOS 18.0, *)
    private var modernTabView: some View {
        @Bindable var store = store
        return TabView(selection: $store.selectedTab) {
            Tab(AppTab.dashboard.title, systemImage: AppTab.dashboard.symbol, value: AppTab.dashboard) {
                DashboardView()
            }

            Tab(AppTab.timeline.title, systemImage: AppTab.timeline.symbol, value: AppTab.timeline) {
                TimelineView()
            }

            Tab(AppTab.analytics.title, systemImage: AppTab.analytics.symbol, value: AppTab.analytics) {
                AnalyticsView()
            }

            Tab(AppTab.statistics.title, systemImage: AppTab.statistics.symbol, value: AppTab.statistics) {
                NavigationStack {
                    StatisticsView()
                }
            }

            Tab(value: AppTab.search, role: .search) {
                SearchView()
            }
        }
        .tint(OperomeTheme.accent)
        .modifier(TabBarMinimizeBehaviorModifier())
    }

    /// Four primary tabs on iOS 17 — five icons crowd the tab bar and the Search item gets clipped.
    private var compactTabView: some View {
        @Bindable var store = store
        return TabView(selection: $store.selectedTab) {
            DashboardView()
                .tabItem { tabLabel(for: .dashboard) }
                .tag(AppTab.dashboard)

            TimelineView()
                .tabItem { tabLabel(for: .timeline) }
                .tag(AppTab.timeline)

            SearchView()
                .tabItem { tabLabel(for: .search) }
                .tag(AppTab.search)

            NavigationStack {
                StatisticsView()
            }
                .tabItem { tabLabel(for: .statistics) }
                .tag(AppTab.statistics)
        }
        .tint(OperomeTheme.accent)
        .onAppear {
            if store.selectedTab == .analytics {
                store.selectedTab = .statistics
            }
        }
    }

    private func tabLabel(for tab: AppTab) -> some View {
        Label {
            Text(tab.title)
        } icon: {
            Image(systemName: tab.symbol)
                .symbolRenderingMode(.hierarchical)
        }
    }

    private func configureTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()

        let normalIcon = UIColor.secondaryLabel
        let selectedIcon = UIColor(red: 0.18, green: 0.52, blue: 0.72, alpha: 1)

        [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance].forEach { itemAppearance in
            itemAppearance.normal.iconColor = normalIcon
            itemAppearance.normal.titleTextAttributes = [.foregroundColor: normalIcon]
            itemAppearance.selected.iconColor = selectedIcon
            itemAppearance.selected.titleTextAttributes = [.foregroundColor: selectedIcon]
        }

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
        UITabBar.appearance().tintColor = selectedIcon
        UITabBar.appearance().unselectedItemTintColor = normalIcon
    }
}

private struct TabBarMinimizeBehaviorModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.tabBarMinimizeBehavior(.never)
        } else {
            content
        }
    }
}

struct OperomeErrorBanner: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.white)
                .padding(.top, 2)
            Text(message)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(OperomeTheme.danger.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }
}
