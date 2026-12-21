import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: SnapshotStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if let family = WidgetPreviewLaunch.family {
                WidgetPreviewHost(family: family)
            } else if store.showingSetup {
                SetupView()
            } else {
                SnapshotHomeView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BankingTheme.background.ignoresSafeArea())
        .task {
            store.applyLaunchPreviewIfNeeded()
            if store.isConfigured {
                await store.fetchLatest()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            guard WidgetPreviewLaunch.family == nil else { return }
            if phase == .active {
                SnapshotCache.reloadAllWidgetTimelines()
                SnapshotBackgroundRefresh.schedule()
                guard store.isConfigured else { return }
                store.reloadFromCache()
                Task { await store.fetchLatest() }
            } else if phase == .background {
                SnapshotBackgroundRefresh.schedule()
            }
        }
    }
}
