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
        case "large", "brokerageLarge", "retirementLarge", "loansLarge": return .systemLarge
        default: return nil
        }
    }

    static var isBrokerage: Bool {
        previewKind == "brokerageLarge"
    }

    static var isRetirement: Bool {
        previewKind == "retirementLarge"
    }

    static var isLoans: Bool {
        previewKind == "loansLarge"
    }

    private static var previewKind: String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-widgetPreview"),
              arguments.indices.contains(index + 1) else {
            return nil
        }
        return arguments[index + 1]
    }

    static var valuesHidden: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        let kind: String = {
            if isBrokerage { return SnapshotCache.brokerageWidgetKind }
            if isRetirement { return SnapshotCache.retirementWidgetKind }
            if isLoans { return SnapshotCache.loansWidgetKind }
            return SnapshotCache.bankingWidgetKind
        }()
        if arguments.contains("-valuesHidden") {
            SnapshotCache.setValuesHidden(true, for: kind)
            return true
        }
        if arguments.contains("-valuesVisible") {
            SnapshotCache.setValuesHidden(false, for: kind)
            return false
        }
        return SnapshotCache.valuesHidden(for: kind)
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
        let retirementMissing = WidgetPreviewLaunch.isRetirement
            && (snapshot.retirement == nil || !(snapshot.retirement?.missingWidgetAccounts.isEmpty ?? true))
        let loansMissing = WidgetPreviewLaunch.isLoans && snapshot.hasMissingLoansWidgetBalances
        let resolvedPresentation: SnapshotPresentation = {
            if presentation == .updated {
                if brokerageMissing || retirementMissing || loansMissing {
                    return .missingSource
                }
            }
            return presentation
        }()
        let entry = BankingEntry(
            date: Date(),
            snapshot: snapshot,
            presentation: resolvedPresentation,
            valuesHidden: WidgetPreviewLaunch.valuesHidden
        )

        ZStack {
            Color.black.ignoresSafeArea()
            Group {
                if WidgetPreviewLaunch.isBrokerage {
                    LargeBrokerageWidgetView(entry: entry)
                        .padding(16)
                        .frame(width: 364, height: 382, alignment: .topLeading)
                } else if WidgetPreviewLaunch.isRetirement {
                    LargeRetirementWidgetView(entry: entry)
                        .padding(16)
                        .frame(width: 364, height: 382, alignment: .topLeading)
                } else if WidgetPreviewLaunch.isLoans {
                    LargeLoansWidgetView(entry: entry)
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
        var snapshot = SampleSnapshot.make()
        // Preview-only demo values for screenshots. SampleSnapshot stays missing.
        if WidgetPreviewLaunch.isRetirement, presentation == .updated {
            snapshot.retirement = RetirementBalances(
                cadence: .live,
                updatedAt: snapshot.updatedAt,
                source: .connector,
                amazon401k: AccountBalance(
                    balance: 125_000.00,
                    changeAmount: 100.00,
                    changePercent: 1.00,
                    changeBasis: .day,
                    sourceStatus: "ok"
                ),
                rothIra: AccountBalance(
                    balance: 42_500.00,
                    changeAmount: -50.00,
                    changePercent: -0.50,
                    changeBasis: .day,
                    sourceStatus: "ok"
                ),
                traditionalIra: AccountBalance(balance: nil, sourceStatus: "missing")
            )
        }
        if WidgetPreviewLaunch.isLoans, presentation == .updated {
            snapshot.loans = LoanBalances(
                cadence: .monthly,
                updatedAt: snapshot.updatedAt,
                source: .manual,
                dollarBankMortgage: AccountBalance(balance: 285_400.00, sourceStatus: "ok", source: .manual),
                nbtSolarLoan: AccountBalance(balance: 12_850.00, sourceStatus: "ok", source: .manual),
                allyModelYLease: AccountBalance(balance: 18_240.00, sourceStatus: "ok", source: .manual),
                chaletLoan: AccountBalance(balance: 42_000.00, sourceStatus: "ok", source: .manual)
            )
            snapshot.creditCards = CreditCardBalances(
                cadence: .live,
                updatedAt: snapshot.updatedAt,
                source: .connector,
                lowesSynchrony: AccountBalance(balance: 612.45, sourceStatus: "ok", source: .connector)
            )
        }
        state.snapshot = snapshot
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
