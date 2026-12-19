import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: SnapshotStore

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
    }
}
