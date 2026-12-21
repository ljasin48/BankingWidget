import AppIntents
import WidgetKit

/// Per-widget eye toggle. Each kind keeps its own App Group hide flag;
/// toggling one never writes or reloads another.
struct ToggleAccountValuesIntent: AppIntent {
    static var title: LocalizedStringResource = "Show or Hide Account Values"
    static var isDiscoverable = false
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Widget Kind")
    var widgetKind: String

    init() {
        self.widgetKind = SnapshotCache.bankingWidgetKind
    }

    init(widgetKind: String) {
        self.widgetKind = widgetKind
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        SnapshotCache.toggleValuesHidden(for: widgetKind)
        SnapshotCache.reloadWidgetTimeline(ofKind: widgetKind)
        return .result()
    }
}
