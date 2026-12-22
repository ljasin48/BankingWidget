import Foundation

enum SnapshotRefresher {
    /// Loads the snapshot already stored by the snapshot app.
    /// This never asks Financial Advisor or the Grok bot to write a new snapshot.
    static func refresh() async {
        guard KeychainStore.isConfigured else { return }
        _ = await SnapshotSync.fetchAndCache()
    }
}
