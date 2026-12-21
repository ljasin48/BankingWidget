import SwiftUI

struct SnapshotHomeView: View {
    @EnvironmentObject private var store: SnapshotStore
    @State private var showingSettings = false

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let banner = banner {
                        bannerView(banner)
                    }
                    balancesCard
                    recentCard
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .refreshable {
                await store.refresh()
            }
            .scrollBounceBehavior(.always)
        }
        .background(BankingTheme.background)
        .foregroundStyle(BankingTheme.text)
        .sheet(isPresented: $showingSettings) {
            SettingsView()
                .environmentObject(store)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Banking")
                    .font(.system(size: 34, weight: .bold))
                Text(updatedSubtitle)
                    .foregroundStyle(BankingTheme.secondary)
            }
            Spacer()
            Button {
                showingSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.title3)
                    .foregroundStyle(BankingTheme.secondary)
                    .padding(10)
                    .background(BankingTheme.card, in: Circle())
            }
            .accessibilityLabel("Settings")
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }

    private var updatedSubtitle: String {
        guard let snapshot = store.snapshot else { return "No snapshot yet" }
        return SnapshotFormatting.updatedLine(snapshot.updatedAt)
    }

    private var banner: (title: String, message: String, color: Color)? {
        switch store.presentation {
        case .stale:
            return ("Snapshot is stale", "These figures are from an older snapshot. Pull down to load the latest snapshot.", BankingTheme.stale)
        case .error:
            return ("Refresh failed", store.cache.lastFetchError ?? "The snapshot app could not be read. Showing the last good balances.", BankingTheme.danger)
        case .offline:
            return ("No network", "Showing the last snapshot saved on this iPhone.", BankingTheme.cached)
        case .missingSource:
            return ("Partial snapshot", "One or more sources could not be read. Other balances are from this snapshot.", BankingTheme.danger)
        case .refreshing:
            return ("Refreshing", "Loading the latest snapshot.", BankingTheme.green)
        default:
            return nil
        }
    }

    private func bannerView(_ banner: (title: String, message: String, color: Color)) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(banner.color)
                .frame(width: 8, height: 8)
                .padding(.top, 6)
            VStack(alignment: .leading, spacing: 4) {
                Text(banner.title)
                    .font(.headline)
                Text(banner.message)
                    .font(.subheadline)
                    .foregroundStyle(BankingTheme.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(banner.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var balancesCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Balances")
                    .foregroundStyle(BankingTheme.secondary)
                Spacer()
                Text(balancesTrailing)
                    .foregroundStyle(BankingTheme.secondary)
            }
            .font(.subheadline)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            ForEach(BankingAccount.allCases) { account in
                balanceRow(account)
                if account != .platinum {
                    Divider().background(BankingTheme.divider).padding(.leading, 58)
                }
            }
        }
        .background(BankingTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var balancesTrailing: String {
        switch store.presentation {
        case .stale: "Last good snapshot"
        case .error, .offline: "Cached"
        default: "Robinhood"
        }
    }

    private func balanceRow(_ account: BankingAccount) -> some View {
        let balance = store.snapshot?.balance(for: account)
        let missing = balance?.isMissing ?? true
        return HStack(spacing: 12) {
            Circle()
                .fill(tint(for: account).opacity(0.25))
                .frame(width: 36, height: 36)
                .overlay {
                    Text(account == .platinum ? "P" : String(account.displayName.prefix(1)))
                        .font(.headline)
                        .foregroundStyle(tint(for: account))
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(account.displayName)
                    .font(.headline)
                Text(missing ? "Source missing" : (account == .platinum ? "Card balance" : "Available"))
                    .font(.caption)
                    .foregroundStyle(BankingTheme.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                if missing {
                    Text("Unavailable")
                        .font(.headline)
                        .foregroundStyle(BankingTheme.danger)
                } else if let value = balance?.balance {
                    Text(SnapshotFormatting.currency(value))
                        .font(.headline)
                    if account == .platinum, let available = balance?.availableCredit {
                        Text("\(SnapshotFormatting.currency(available)) available")
                            .font(.caption)
                            .foregroundStyle(BankingTheme.secondary)
                    }
                    if account == .platinum, let pendingTotal = store.snapshot?.pendingTransactionTotal(for: .platinum) {
                        Text("\(SnapshotFormatting.signedCurrency(pendingTotal)) pending")
                            .font(.caption)
                            .foregroundStyle(BankingTheme.secondary)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var recentCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Recent")
                    .foregroundStyle(BankingTheme.secondary)
                Spacer()
                Text(recentTrailing)
                    .foregroundStyle(BankingTheme.secondary)
            }
            .font(.subheadline)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            if store.presentation == .missingSource || store.snapshot?.platinum.isMissing == true {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Card activity")
                            .font(.headline)
                        Text("Platinum Card source missing")
                            .font(.caption)
                            .foregroundStyle(BankingTheme.secondary)
                    }
                    Spacer()
                    Text("—")
                        .foregroundStyle(BankingTheme.secondary)
                }
                .padding(16)
                Divider().background(BankingTheme.divider)
            }

            let transactions = store.snapshot?.transactions.sorted { $0.date > $1.date } ?? []
            if transactions.isEmpty {
                Text("No recent transactions")
                    .foregroundStyle(BankingTheme.secondary)
                    .padding(16)
            } else {
                ForEach(Array(transactions.prefix(5).enumerated()), id: \.element.id) { index, txn in
                    transactionRow(txn)
                    if index < min(transactions.count, 5) - 1 {
                        Divider().background(BankingTheme.divider).padding(.leading, 16)
                    }
                }
            }
        }
        .background(BankingTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var recentTrailing: String {
        switch store.presentation {
        case .stale:
            if let date = store.snapshot?.updatedAt {
                return "As of \(SnapshotFormatting.transactionDate(date))"
            }
            return "Stale"
        case .error, .missingSource: return "Partial"
        case .offline: return "Cached"
        case .refreshing: return "Showing last snapshot"
        default:
            let count = min(store.snapshot?.transactions.count ?? 0, 5)
            return "\(count) of latest"
        }
    }

    private func transactionRow(_ txn: BankingTransaction) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(txn.merchant)
                        .font(.subheadline)
                        .foregroundStyle(BankingTheme.secondary)
                    if txn.pending {
                        Text("Pending")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(BankingTheme.pending.opacity(0.2), in: Capsule())
                            .foregroundStyle(BankingTheme.pending)
                    }
                }
                Text("\(SnapshotFormatting.transactionDate(txn.date)) · \(txn.account.displayName)")
                    .font(.caption)
                    .foregroundStyle(BankingTheme.secondary)
            }
            Spacer()
            Text(SnapshotFormatting.signedCurrency(txn.amount))
                .font(.subheadline)
                .foregroundStyle(txn.amount > 0 ? BankingTheme.income.opacity(0.8) : BankingTheme.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func tint(for account: BankingAccount) -> Color {
        switch account {
        case .checking: BankingTheme.checkingTint
        case .savings: BankingTheme.savingsTint
        case .platinum: BankingTheme.platinumTint
        }
    }
}
