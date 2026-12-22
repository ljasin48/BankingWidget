import AppIntents
import SwiftUI
import WidgetKit

/// Rows on the large Loans widget. Loan balances come from `loans.*`;
/// MyLowe's Card comes from live `creditCards.lowesSynchrony`.
enum LoansWidgetRow: Identifiable, Equatable {
    case loan(LoanAccount)
    case lowesCard

    var id: String {
        switch self {
        case .loan(let account): account.id
        case .lowesCard: "lowesSynchrony"
        }
    }

    static var all: [LoansWidgetRow] {
        LoanAccount.widgetAccounts.map { .loan($0) } + [.lowesCard]
    }

    var displayName: String {
        switch self {
        case .loan(let account): account.displayName
        case .lowesCard: "MyLowe's Card"
        }
    }

    var institutionLabel: String {
        switch self {
        case .loan(let account): account.institutionLabel
        case .lowesCard: "Lowe's · Synchrony"
        }
    }
}

struct LoansWidgetHeader: View {
    var valuesHidden: Bool

    var body: some View {
        ZStack {
            HStack(spacing: 8) {
                Image(systemName: "building.columns.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(BankingTheme.text)
                    .frame(width: 17, height: 21)
                    .accessibilityHidden(true)
                Text("Loans")
                    .font(.headline)
                    .foregroundStyle(BankingTheme.text)
            }
            .frame(maxWidth: .infinity)

            HStack {
                Spacer()
                Button(intent: ToggleAccountValuesIntent(widgetKind: SnapshotCache.loansWidgetKind)) {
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

struct LoansRowIcon: View {
    var row: LoansWidgetRow

    var body: some View {
        Group {
            switch row {
            case .loan(let account):
                if let asset = account.logoAssetName {
                    Image(asset)
                        .resizable()
                        .scaledToFit()
                } else if let system = account.systemImageName {
                    Image(systemName: system)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(BankingTheme.secondary)
                        .padding(2)
                } else if let emoji = account.emojiIcon {
                    Text(emoji)
                        .font(.system(size: 16))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            case .lowesCard:
                Image("LowesLogo")
                    .resizable()
                    .scaledToFit()
            }
        }
        .frame(width: 20, height: 20)
        .accessibilityHidden(true)
    }
}

struct LargeLoansWidgetView: View {
    var entry: BankingEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LoansWidgetHeader(valuesHidden: entry.valuesHidden)
                .padding(.bottom, 8)
            Rectangle()
                .fill(BankingTheme.divider)
                .frame(height: 1)
                .padding(.bottom, 10)

            ForEach(LoansWidgetRow.all) { row in
                Link(destination: row.openHopURL) {
                    accountSection(row)
                        .contentShape(Rectangle())
                }
                if row != .lowesCard {
                    Rectangle()
                        .fill(BankingTheme.divider)
                        .frame(height: 1)
                        .padding(.vertical, 6)
                }
            }

            Spacer(minLength: 8)
            WidgetFooter(text: largeFooter, color: footerColor)
        }
    }

    private func balance(for row: LoansWidgetRow) -> AccountBalance {
        switch row {
        case .loan(let account):
            return entry.snapshot?.loanBalance(for: account)
                ?? AccountBalance(balance: nil, sourceStatus: "missing")
        case .lowesCard:
            return entry.snapshot?.creditCardBalance(for: .lowesSynchrony)
                ?? AccountBalance(balance: nil, sourceStatus: "missing")
        }
    }

    private func accountSection(_ row: LoansWidgetRow) -> some View {
        let accountBalance = balance(for: row)
        let missing = accountBalance.isMissing
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 8) {
                LoansRowIcon(row: row)
                Text(row.displayName)
                    .font(.headline)
                    .foregroundStyle(BankingTheme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer()
                if missing {
                    Text(entry.presentation == .error ? "Unavailable" : "Missing")
                        .font(.headline)
                        .foregroundStyle(BankingTheme.danger)
                } else if let value = accountBalance.balance {
                    Text(SnapshotFormatting.currency(value, hidden: entry.valuesHidden))
                        .font(.headline)
                }
            }
            Text(missing ? "Source missing" : row.institutionLabel)
                .font(.caption)
                .foregroundStyle(BankingTheme.tertiary)
                .padding(.leading, 28)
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
            return snapshot.error ?? "Refresh failed. Previous balances kept."
        case .offline:
            return "No network. Cached snapshot from \(SnapshotFormatting.timeET(snapshot.updatedAt))."
        case .missingSource:
            return "One or more loan balances are missing from this snapshot."
        default:
            if snapshot.hasMissingLoansWidgetBalances {
                return "Loan balances are missing from this snapshot."
            }
            if let loansUpdated = snapshot.loans?.updatedAt {
                return SnapshotFormatting.updatedLine(loansUpdated)
            }
            return SnapshotFormatting.updatedLine(snapshot.updatedAt)
        }
    }

    private var footerColor: Color {
        switch entry.presentation {
        case .stale: BankingTheme.stale
        case .error, .missingSource: BankingTheme.danger
        default:
            if let snapshot = entry.snapshot, snapshot.hasMissingLoansWidgetBalances {
                BankingTheme.danger
            } else {
                BankingTheme.secondary
            }
        }
    }
}
