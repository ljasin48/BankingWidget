import AppIntents
import WidgetKit

struct RefreshSnapshotIntent: AppIntent {
    static var title: LocalizedStringResource = "Refresh Banking Snapshot"
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        if SnapshotCache.isRefreshing {
            return .result()
        }
        SnapshotCache.setRefreshing(true)
        SnapshotCache.reloadAllWidgetTimelines()
        await SnapshotRefresher.refresh()
        SnapshotCache.setRefreshing(false)
        SnapshotCache.reloadAllWidgetTimelines()
        return .result()
    }
}
