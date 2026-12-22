import AppIntents
import SwiftUI
import WidgetKit

struct BankingEntry: TimelineEntry {
    let date: Date
    let snapshot: BankingSnapshot?
    let presentation: SnapshotPresentation
    var valuesHidden: Bool = false
}

struct WidgetHeader: View {
    var valuesHidden: Bool

    var body: some View {
        ZStack {
            HStack(spacing: 8) {
                Image("BankingFeather")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 17, height: 21)
                    .accessibilityHidden(true)
                Text("Robinhood Banking")
                    .font(.headline)
                    .foregroundStyle(BankingTheme.text)
            }
            .frame(maxWidth: .infinity)

            HStack {
                Spacer()
                Button(intent: ToggleAccountValuesIntent(widgetKind: SnapshotCache.bankingWidgetKind)) {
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

struct WidgetFooter: View {
    var text: String
    var color: Color

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Text(text)
                .font(.caption)
                .foregroundStyle(color)
                .lineLimit(2)
            Spacer(minLength: 8)
            Button(intent: RefreshSnapshotIntent()) {
                Image(systemName: "arrow.clockwise")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(BankingTheme.secondary)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Refresh")
        }
    }
}

struct MediumBankingWidgetView: View {
    var entry: BankingEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            WidgetHeader(valuesHidden: entry.valuesHidden)
            HStack(alignment: .top, spacing: 8) {
                Link(destination: BankingAccount.checking.openHopURL) {
                    mediumColumn(.checking)
                        .contentShape(Rectangle())
                }
                Link(destination: BankingAccount.savings.openHopURL) {
                    mediumColumn(.savings)
                        .contentShape(Rectangle())
                }
                Link(destination: BankingAccount.platinum.openHopURL) {
                    mediumColumn(.platinum)
                        .contentShape(Rectangle())
                }
            }
            Spacer(minLength: 0)
            WidgetFooter(text: mediumFooter, color: footerColor)
        }
    }

    private func mediumColumn(_ account: BankingAccount) -> some View {
        let balance = entry.snapshot?.balance(for: account)
        let missing = balance?.isMissing ?? true
        return VStack(alignment: .leading, spacing: 4) {
            Text(account.displayName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(missing ? BankingTheme.danger : BankingTheme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if missing {
                Text(entry.presentation == .missingSource ? "Missing" : "Unavailable")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(BankingTheme.danger)
                if account == .platinum {
                    Text("source error")
                        .font(.caption2)
                        .foregroundStyle(BankingTheme.danger.opacity(0.8))
                }
            } else if let value = balance?.balance {
                Text(SnapshotFormatting.currency(value, hidden: entry.valuesHidden))
                    .font(.subheadline.weight(.semibold))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                if account == .platinum, let available = balance?.availableCredit {
                    Text("\(SnapshotFormatting.currency(available, hidden: entry.valuesHidden)) available")
                        .font(.caption2)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .foregroundStyle(BankingTheme.tertiary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var mediumFooter: String {
        guard let snapshot = entry.snapshot else { return "Open Banking to set up" }
        switch entry.presentation {
        case .refreshing:
            return "Refreshing…"
        case .stale:
            return "Last updated \(SnapshotFormatting.transactionDate(snapshot.updatedAt)), \(SnapshotFormatting.timeET(snapshot.updatedAt))."
        case .error:
            return snapshot.error ?? "Refresh failed. Previous checking and savings kept."
        case .offline:
            return "No network. Cached snapshot from \(SnapshotFormatting.timeET(snapshot.updatedAt))."
        case .missingSource:
            return "Platinum Card could not be read. Other balances are from this snapshot."
        default:
            return SnapshotFormatting.shortUpdated(snapshot.updatedAt)
        }
    }

    private var footerColor: Color {
        switch entry.presentation {
        case .stale: BankingTheme.stale
        case .error, .missingSource: BankingTheme.danger
        default: BankingTheme.secondary
        }
    }
}

struct LargeBankingWidgetView: View {
    var entry: BankingEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(valuesHidden: entry.valuesHidden)
                .padding(.bottom, 8)
            Rectangle()
                .fill(BankingTheme.divider)
                .frame(height: 1)
                .padding(.bottom, 10)

            ForEach(largeAccounts, id: \.self) { account in
                Link(destination: account.openHopURL) {
                    accountSection(account)
                        .contentShape(Rectangle())
                }
                if account != .platinum {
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

    private var largeAccounts: [BankingAccount] {
        [.savings, .checking, .platinum]
    }

    private func accountSection(_ account: BankingAccount) -> some View {
        let balance = entry.snapshot?.balance(for: account)
        let missing = balance?.isMissing ?? true
        let txn = entry.snapshot?.latestTransaction(for: account)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(account.displayName)
                    .font(.headline)
                    .foregroundStyle(missing ? BankingTheme.danger : BankingTheme.text)
                Spacer()
                if missing {
                    Text(entry.presentation == .error ? "Unavailable" : "Missing")
                        .font(.headline)
                        .foregroundStyle(BankingTheme.danger)
                } else if let value = balance?.balance {
                    Text(SnapshotFormatting.currency(value, hidden: entry.valuesHidden))
                        .font(.headline)
                }
            }
            if account == .platinum, !missing, let available = balance?.availableCredit {
                Text("\(SnapshotFormatting.currency(available, hidden: entry.valuesHidden)) available")
                    .font(.caption2)
                    .foregroundStyle(BankingTheme.tertiary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            if account == .platinum, !missing, let pendingTotal = entry.snapshot?.pendingTransactionTotal(for: .platinum) {
                Text("\(SnapshotFormatting.signedCurrency(pendingTotal, hidden: entry.valuesHidden)) pending")
                    .font(.caption2)
                    .foregroundStyle(BankingTheme.tertiary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            if missing {
                Text(account == .platinum ? "source error" : "Source missing")
                    .font(.caption)
                    .foregroundStyle(BankingTheme.danger.opacity(0.85))
            } else if let txn {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 6) {
                            Text(txn.merchant)
                                .font(.caption2)
                                .foregroundStyle(BankingTheme.secondary)
                            if txn.pending {
                                Text("Pending")
                                    .font(.system(size: 9, weight: .semibold))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(BankingTheme.pending.opacity(0.16), in: Capsule())
                                    .foregroundStyle(BankingTheme.pending.opacity(0.75))
                            }
                        }
                        Text(SnapshotFormatting.transactionDate(txn.date))
                            .font(.caption2)
                            .foregroundStyle(BankingTheme.tertiary)
                    }
                    Spacer()
                    Text(SnapshotFormatting.signedCurrency(txn.amount, hidden: entry.valuesHidden))
                        .font(.caption2)
                        .foregroundStyle(txn.amount > 0 ? BankingTheme.income.opacity(0.78) : BankingTheme.secondary)
                }
            } else {
                Text("No recent activity")
                    .font(.caption)
                    .foregroundStyle(BankingTheme.tertiary)
            }
        }
    }

    private var largeFooter: String {
        guard let snapshot = entry.snapshot else { return "Open Banking to set up" }
        switch entry.presentation {
        case .refreshing:
            return "Refreshing…"
        case .stale:
            return "Last updated \(SnapshotFormatting.transactionDate(snapshot.updatedAt)), \(SnapshotFormatting.timeET(snapshot.updatedAt))."
        case .error:
            return snapshot.error ?? "Refresh failed. Previous checking and savings kept."
        case .offline:
            return "No network. Cached snapshot from \(SnapshotFormatting.timeET(snapshot.updatedAt))."
        case .missingSource:
            return "Platinum Card could not be read. Other balances are from this snapshot."
        default:
            return SnapshotFormatting.updatedLine(snapshot.updatedAt)
        }
    }

    private var footerColor: Color {
        switch entry.presentation {
        case .stale: BankingTheme.stale
        case .error, .missingSource: BankingTheme.danger
        default: BankingTheme.secondary
        }
    }
}
