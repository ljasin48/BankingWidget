import SwiftUI

@main
struct RobinhoodBankingApp: App {
    @StateObject private var store = SnapshotStore()

    init() {
        SnapshotBackgroundRefresh.register()
        SnapshotBackgroundRefresh.schedule()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    guard url.scheme == "robinhoodbanking" else { return }
                    Task { await store.fetchLatest() }
                }
        }
    }
}
