import AppIntents
import SwiftUI
import WidgetKit

struct BrokerageWidgetHeader: View {
    var valuesHidden: Bool

    var body: some View {
        ZStack {
            HStack(spacing: 8) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(BankingTheme.text)
                    .frame(width: 17, height: 21)
                    .accessibilityHidden(true)
                Text("Investments")
                    .font(.headline)
                    .foregroundStyle(BankingTheme.text)
            }
            .frame(maxWidth: .infinity)

            HStack {
                Spacer()
                Button(intent: ToggleAccountValuesIntent(widgetKind: SnapshotCache.brokerageWidgetKind)) {
                    Image(systemName: valuesHidden ? "eye.slash" : "eye")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(BankingTheme.secondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(valuesHidden ? "Show account values" : "Hide account values")
            }
        }
    }
}

struct LargeBrokerageWidgetView: View {
    var entry: BankingEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BrokerageWidgetHeader(valuesHidden: entry.valuesHidden)
                .padding(.bottom, 8)
            Rectangle()
                .fill(BankingTheme.divider)
                .frame(height: 1)
                .padding(.bottom, 10)

            ForEach(BrokerageAccount.allCases) { account in
                Link(destination: account.openHopURL) {
                    accountSection(account)
                        .contentShape(Rectangle())
                }
                if account != .fidelityHsa {
                    Rectangle()
                        .fill(BankingTheme.divider)
                        .frame(height: 1)
                        .padding(.vertical, 8)
                }
            }

            Spacer(minLength: 8)
            WidgetFooter(text: largeFooter, color: footerColor)
        }
    }

    private func accountSection(_ account: BrokerageAccount) -> some View {
        let balance = entry.snapshot?.brokerageBalance(for: account)
        let missing = balance?.isMissing ?? true
        let changeAmount = balance?.changeAmount
        let changePercent = balance?.changePercent
        let showsChange = !missing && changeAmount != nil && changePercent != nil
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                Image(account.logoAssetName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                    .accessibilityHidden(true)
                Text(account.displayName)
                    .font(.headline)
                    .foregroundStyle(BankingTheme.text)
                Spacer()
                if missing {
                    Text(entry.presentation == .error ? "Unavailable" : "Missing")
                        .font(.headline)
                        .foregroundStyle(BankingTheme.danger)
                } else if let value = balance?.balance {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(SnapshotFormatting.currency(value, hidden: entry.valuesHidden))
                            .font(.headline)
                        if showsChange, let changeAmount, let changePercent {
                            Text(
                                SnapshotFormatting.balanceChange(
                                    amount: changeAmount,
                                    percent: changePercent,
                                    hidden: entry.valuesHidden
                                )
                            )
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(changeColor(for: changeAmount))
                        }
                    }
                }
            }
            Text(missing ? "Source missing" : account.institutionLabel)
                .font(.caption)
                .foregroundStyle(BankingTheme.tertiary)
                .padding(.leading, 28)
        }
    }

    private func changeColor(for amount: Double) -> Color {
        if amount > 0 { return BankingTheme.green }
        if amount < 0 { return BankingTheme.danger }
        return BankingTheme.secondary
    }

    private var largeFooter: String {
        guard let snapshot = entry.snapshot else { return "Open Banking to set up" }
        switch entry.presentation {
        case .refreshing:
            return "Refreshing…"
        case .stale:
            return "Last updated \(SnapshotFormatting.transactionDate(snapshot.updatedAt)), \(SnapshotFormatting.timeET(snapshot.updatedAt))."
        case .error:
            return snapshot.error ?? "Refresh failed. Previous balances kept."
        case .offline:
            return "No network. Cached snapshot from \(SnapshotFormatting.timeET(snapshot.updatedAt))."
        case .missingSource:
            return "One or more brokerage balances are missing from this snapshot."
        default:
            if snapshot.brokerage == nil || !(snapshot.brokerage?.missingAccounts.isEmpty ?? true) {
                return "Brokerage balances are missing from this snapshot."
            }
            return SnapshotFormatting.updatedLine(snapshot.updatedAt)
        }
    }

    private var footerColor: Color {
        switch entry.presentation {
        case .stale: BankingTheme.stale
        case .error, .missingSource: BankingTheme.danger
        default:
            if let snapshot = entry.snapshot,
               snapshot.brokerage == nil || !(snapshot.brokerage?.missingAccounts.isEmpty ?? true) {
                BankingTheme.danger
            } else {
                BankingTheme.secondary
            }
        }
    }
}
