import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: SnapshotStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if store.showingSetup {
                SetupView()
            } else {
                SnapshotHomeView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BankingTheme.background.ignoresSafeArea())
        .task {
            if store.isConfigured {
                await store.fetchLatest()
            }
        }
        .onChange(of: scenePhase) { _, phase in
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
