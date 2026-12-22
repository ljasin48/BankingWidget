import SwiftUI
import WidgetKit

struct RetirementProvider: TimelineProvider {
    func placeholder(in context: Context) -> BankingEntry {
        BankingEntry(date: Date(), snapshot: nil, presentation: .setup, valuesHidden: SnapshotCache.valuesHidden(for: SnapshotCache.retirementWidgetKind))
    }

    func getSnapshot(in context: Context, completion: @escaping (BankingEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BankingEntry>) -> Void) {
        // Read App Group cache immediately (including valuesHidden). Network fetch
        // stays on the app / refresh-button paths so a toggle cannot stall or loop.
        let entry = currentEntry()
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func currentEntry() -> BankingEntry {
        let state = SnapshotCache.load()
        let presentation = SnapshotPresentationResolver.presentation(for: state, isRefreshing: SnapshotCache.isRefreshing)
        let snapshot = SnapshotPresentationResolver.displaySnapshot(for: state, presentation: presentation)
        return BankingEntry(
            date: Date(),
            snapshot: snapshot,
            presentation: retirementPresentation(base: presentation, snapshot: snapshot),
            valuesHidden: SnapshotCache.valuesHidden(for: SnapshotCache.retirementWidgetKind)
        )
    }

    private func retirementPresentation(base: SnapshotPresentation, snapshot: BankingSnapshot?) -> SnapshotPresentation {
        guard let snapshot else { return base }
        switch base {
        case .updated:
            if snapshot.retirement == nil || !(snapshot.retirement?.missingWidgetAccounts.isEmpty ?? true) {
                return .missingSource
            }
            return .updated
        default:
            return base
        }
    }
}

struct RetirementWidget: Widget {
    let kind = SnapshotCache.retirementWidgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RetirementProvider()) { entry in
            LargeRetirementWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    BankingTheme.card
                }
        }
        .configurationDisplayName("Retirement")
        .description("Amazon 401k and Roth IRA balances.")
        .supportedFamilies([.systemLarge])
    }
}
