import SwiftUI
import WidgetKit

struct BrokerageProvider: TimelineProvider {
    func placeholder(in context: Context) -> BankingEntry {
        BankingEntry(date: Date(), snapshot: SampleSnapshot.make(), presentation: .updated, valuesHidden: SnapshotCache.valuesHidden(for: SnapshotCache.brokerageWidgetKind))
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
        SnapshotCache.seedSampleIfNeeded()
        let state = SnapshotCache.load()
        let presentation = SnapshotPresentationResolver.presentation(for: state, isRefreshing: SnapshotCache.isRefreshing)
        let snapshot = SnapshotPresentationResolver.displaySnapshot(for: state, presentation: presentation)
        let resolved = snapshot ?? SampleSnapshot.make()
        return BankingEntry(
            date: Date(),
            snapshot: resolved,
            presentation: brokeragePresentation(base: presentation == .setup ? .updated : presentation, snapshot: resolved),
            valuesHidden: SnapshotCache.valuesHidden(for: SnapshotCache.brokerageWidgetKind)
        )
    }

    private func brokeragePresentation(base: SnapshotPresentation, snapshot: BankingSnapshot) -> SnapshotPresentation {
        switch base {
        case .updated, .setup:
            if snapshot.brokerage == nil || !(snapshot.brokerage?.missingAccounts.isEmpty ?? true) {
                return .missingSource
            }
            return .updated
        default:
            return base
        }
    }
}

struct BrokerageWidget: Widget {
    let kind = SnapshotCache.brokerageWidgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BrokerageProvider()) { entry in
            LargeBrokerageWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    BankingTheme.card
                }
        }
        .configurationDisplayName("Brokerage")
        .description("Stonks, Grok Bot, and Fidelity HSA balances.")
        .supportedFamilies([.systemLarge])
    }
}

#Preview(as: .systemLarge) {
    BrokerageWidget()
} timeline: {
    BankingEntry(date: .now, snapshot: SampleSnapshot.make(), presentation: .missingSource, valuesHidden: false)
}
