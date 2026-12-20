import SwiftUI
import WidgetKit

struct BankingProvider: TimelineProvider {
    func placeholder(in context: Context) -> BankingEntry {
        BankingEntry(date: Date(), snapshot: SampleSnapshot.make(), presentation: .updated, valuesHidden: SnapshotCache.valuesHidden)
    }

    func getSnapshot(in context: Context, completion: @escaping (BankingEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BankingEntry>) -> Void) {
        Task {
            if KeychainStore.isConfigured {
                await SnapshotSync.fetchAndCache()
            }
            let entry = currentEntry()
            let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    private func currentEntry() -> BankingEntry {
        SnapshotCache.seedSampleIfNeeded()
        let state = SnapshotCache.load()
        let presentation = SnapshotPresentationResolver.presentation(for: state, isRefreshing: SnapshotCache.isRefreshing)
        let snapshot = SnapshotPresentationResolver.displaySnapshot(for: state, presentation: presentation)
        return BankingEntry(
            date: Date(),
            snapshot: snapshot ?? SampleSnapshot.make(),
            presentation: presentation == .setup ? .updated : presentation,
            valuesHidden: SnapshotCache.valuesHidden
        )
    }
}

struct BankingWidget: Widget {
    let kind = "BankingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BankingProvider()) { entry in
            BankingWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    BankingTheme.card
                }
        }
        .configurationDisplayName("Banking")
        .description("Checking, savings, Platinum Card, and the latest activity.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct BankingWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: BankingEntry

    var body: some View {
        switch family {
        case .systemLarge:
            LargeBankingWidgetView(entry: entry)
        default:
            MediumBankingWidgetView(entry: entry)
        }
    }
}

#Preview(as: .systemLarge) {
    BankingWidget()
} timeline: {
    BankingEntry(date: .now, snapshot: SampleSnapshot.make(), presentation: .updated, valuesHidden: false)
}

#Preview(as: .systemMedium) {
    BankingWidget()
} timeline: {
    BankingEntry(date: .now, snapshot: SampleSnapshot.make(), presentation: .updated, valuesHidden: false)
}
