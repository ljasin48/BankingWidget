import AppIntents
import WidgetKit

struct ToggleAccountValuesIntent: AppIntent {
    static var title: LocalizedStringResource = "Show or Hide Account Values"
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        SnapshotCache.toggleValuesHidden()
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
