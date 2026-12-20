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
        WidgetCenter.shared.reloadAllTimelines()
        await SnapshotRefresher.refresh()
        SnapshotCache.setRefreshing(false)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
