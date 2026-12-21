import SwiftUI
import WidgetKit

enum WidgetPreviewLaunch {
    static var family: WidgetFamily? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-widgetPreview"),
              arguments.indices.contains(index + 1) else {
            return nil
        }
        switch arguments[index + 1] {
        case "medium": return .systemMedium
        case "large": return .systemLarge
        case "brokerageLarge": return .systemLarge
        default: return nil
        }
    }

    static var isBrokerage: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-widgetPreview"),
              arguments.indices.contains(index + 1) else {
            return false
        }
        return arguments[index + 1] == "brokerageLarge"
    }

    static var valuesHidden: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-valuesHidden") {
            SnapshotCache.setValuesHidden(true)
            return true
        }
        if arguments.contains("-valuesVisible") {
            SnapshotCache.setValuesHidden(false)
            return false
        }
        return SnapshotCache.valuesHidden
    }

    static var presentation: SnapshotPresentation {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-previewState"),
              arguments.indices.contains(index + 1),
              let preview = SnapshotPreviewState(rawValue: arguments[index + 1]) else {
            return .updated
        }
        switch preview {
        case .stale: return .stale
        case .error: return .error
        case .offline: return .offline
        case .missingSource: return .missingSource
        default: return .updated
        }
    }
}

struct WidgetPreviewHost: View {
    var family: WidgetFamily

    var body: some View {
        let presentation = WidgetPreviewLaunch.presentation
        let snapshot = SnapshotPresentationResolver.displaySnapshot(
            for: previewState(presentation),
            presentation: presentation
        ) ?? SampleSnapshot.make()
        let brokerageMissing = WidgetPreviewLaunch.isBrokerage
            && (snapshot.brokerage == nil || !(snapshot.brokerage?.missingAccounts.isEmpty ?? true))
        let entry = BankingEntry(
            date: Date(),
            snapshot: snapshot,
            presentation: brokerageMissing && presentation == .updated ? .missingSource : presentation,
            valuesHidden: WidgetPreviewLaunch.valuesHidden
        )

        ZStack {
            Color.black.ignoresSafeArea()
            Group {
                if WidgetPreviewLaunch.isBrokerage {
                    LargeBrokerageWidgetView(entry: entry)
                        .padding(16)
                        .frame(width: 364, height: 382, alignment: .topLeading)
                } else if family == .systemLarge {
                    LargeBankingWidgetView(entry: entry)
                        .padding(16)
                        .frame(width: 364, height: 382, alignment: .topLeading)
                } else {
                    MediumBankingWidgetView(entry: entry)
                        .padding(16)
                        .frame(width: 364, height: 170, alignment: .topLeading)
                }
            }
            .background(BankingTheme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    private func previewState(_ presentation: SnapshotPresentation) -> CachedBankingState {
        var state = CachedBankingState.empty
        state.snapshot = SampleSnapshot.make()
        state.lastGoodSnapshot = state.snapshot
        switch presentation {
        case .stale: state.previewState = .stale
        case .error: state.previewState = .error
        case .offline: state.previewState = .offline
        case .missingSource: state.previewState = .missingSource
        default: state.previewState = .updated
        }
        return state
    }
}
