import SwiftUI
import WidgetKit

struct LoansProvider: TimelineProvider {
    func placeholder(in context: Context) -> BankingEntry {
        BankingEntry(date: Date(), snapshot: nil, presentation: .setup, valuesHidden: SnapshotCache.valuesHidden(for: SnapshotCache.loansWidgetKind))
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
            presentation: loansPresentation(base: presentation, snapshot: snapshot),
            valuesHidden: SnapshotCache.valuesHidden(for: SnapshotCache.loansWidgetKind)
        )
    }

    private func loansPresentation(base: SnapshotPresentation, snapshot: BankingSnapshot?) -> SnapshotPresentation {
        guard let snapshot else { return base }
        switch base {
        case .updated:
            if snapshot.hasMissingLoansWidgetBalances {
                return .missingSource
            }
            return .updated
        default:
            return base
        }
    }
}

struct LoansWidget: Widget {
    let kind = SnapshotCache.loansWidgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LoansProvider()) { entry in
            LargeLoansWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    BankingTheme.card
                }
        }
        .configurationDisplayName("Loans")
        .description("Mortgage, auto, solar, Chalet, and MyLowe's Card balances.")
        .supportedFamilies([.systemLarge])
    }
}
