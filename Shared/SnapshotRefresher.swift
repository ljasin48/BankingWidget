import Foundation

enum SnapshotRefresher {
    /// Loads the snapshot already stored by the snapshot app.
    /// This never asks Financial Advisor or the Grok bot to write a new snapshot.
    static func refresh() async {
        var state = SnapshotCache.load()
        if !KeychainStore.isConfigured || state.usingSampleData {
            try? await Task.sleep(for: .milliseconds(600))
            let sample = SampleSnapshot.make()
            state.snapshot = sample
            state.lastGoodSnapshot = sample
            state.lastFetchError = nil
            state.lastFetchFailedAt = nil
            state.lastFetchWasOffline = false
            state.usingSampleData = true
            SnapshotCache.save(state)
            return
        }

        _ = await SnapshotSync.fetchAndCache()
    }
}
