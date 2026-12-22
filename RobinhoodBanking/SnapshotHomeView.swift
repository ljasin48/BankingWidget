import SwiftUI

struct SnapshotHomeView: View {
    @EnvironmentObject private var store: SnapshotStore
    @State private var showingSettings = false
    @State private var valuesHidden = SnapshotCache.appValuesHidden

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let banner = banner {
                        bannerView(banner)
                    }
                    assetsCard
                    liabilitiesCard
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
        .onAppear {
            valuesHidden = SnapshotCache.appValuesHidden
        }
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
            HStack(spacing: 8) {
                Button {
                    valuesHidden.toggle()
                    SnapshotCache.setAppValuesHidden(valuesHidden)
                } label: {
                    Image(systemName: valuesHidden ? "eye.slash" : "eye")
                        .font(.title3)
                        .foregroundStyle(BankingTheme.secondary)
                        .padding(10)
                        .background(BankingTheme.card, in: Circle())
                }
                .accessibilityLabel(valuesHidden ? "Show account values" : "Hide account values")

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

    private var assetsCard: some View {
        summaryCard(title: "Assets") {
            sectionLabel("Bank accounts")
            ForEach(bankAccounts, id: \.self) { account in
                accountRow(bankRow(account))
                rowDivider
            }

            sectionLabel("Investments")
            ForEach(BrokerageAccount.allCases) { account in
                accountRow(investmentRow(account))
                rowDivider
            }

            sectionLabel("Retirement")
            ForEach(Array(RetirementAccount.widgetAccounts.enumerated()), id: \.element.id) { index, account in
                accountRow(retirementRow(account))
                if index < RetirementAccount.widgetAccounts.count - 1 {
                    rowDivider
                }
            }
        }
    }

    private var liabilitiesCard: some View {
        summaryCard(title: "Liabilities") {
            sectionLabel("Loans")
            ForEach(LoanAccount.widgetAccounts) { account in
                accountRow(loanRow(account))
                rowDivider
            }

            sectionLabel("Credit cards")
            ForEach(Array(creditCardRows.enumerated()), id: \.element.id) { index, row in
                accountRow(row)
                if index < creditCardRows.count - 1 {
                    rowDivider
                }
            }
        }
    }

    private var bankAccounts: [BankingAccount] {
        [.checking, .savings]
    }

    private var creditCardRows: [AccountSummaryRow] {
        var rows = [platinumRow, lowesRow]
        for account in CreditCardAccount.allCases where account != .lowesSynchrony {
            let balance = store.snapshot?.creditCardBalance(for: account)
                ?? AccountBalance(balance: nil, sourceStatus: "missing")
            if store.snapshot?.creditCards != nil, !balance.isMissing {
                rows.append(capitalOneRow(account, balance: balance))
            }
        }
        return rows
    }

    private func summaryCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.title3.weight(.semibold))
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 8)
            content()
        }
        .padding(.bottom, 8)
        .background(BankingTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.subheadline)
            .foregroundStyle(BankingTheme.secondary)
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 4)
    }

    private var rowDivider: some View {
        Divider()
            .background(BankingTheme.divider)
            .padding(.leading, 56)
    }

    private func accountRow(_ row: AccountSummaryRow) -> some View {
        Button {
            if let target = row.openTarget {
                ExternalAppOpener.open(target: target)
            }
        } label: {
            HStack(alignment: .center, spacing: 12) {
                rowIcon(row)
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.title)
                        .font(.headline)
                        .foregroundStyle(row.missing ? BankingTheme.danger : BankingTheme.text)
                    Text(row.missing ? "Source missing" : row.subtitle)
                        .font(.caption)
                        .foregroundStyle(BankingTheme.secondary)
                    ForEach(row.footnotes, id: \.self) { footnote in
                        Text(footnote)
                            .font(.caption)
                            .foregroundStyle(BankingTheme.tertiary)
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    if row.missing {
                        Text(store.presentation == .error ? "Unavailable" : "Missing")
                            .font(.headline)
                            .foregroundStyle(BankingTheme.danger)
                    } else if let value = row.balance.balance {
                        Text(SnapshotFormatting.currency(value, hidden: valuesHidden))
                            .font(.headline)
                        if row.showsChange,
                           let changeAmount = row.balance.changeAmount,
                           let changePercent = row.balance.changePercent {
                            Text(
                                SnapshotFormatting.balanceChange(
                                    amount: changeAmount,
                                    percent: changePercent,
                                    hidden: valuesHidden
                                )
                            )
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(changeColor(for: changeAmount))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(row.openTarget != nil)
    }

    @ViewBuilder
    private func rowIcon(_ row: AccountSummaryRow) -> some View {
        Group {
            if let asset = row.logoAssetName {
                Image(asset)
                    .resizable()
                    .scaledToFit()
            } else if let system = row.systemImageName {
                Image(systemName: system)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(BankingTheme.secondary)
                    .padding(3)
            } else if let emoji = row.emojiIcon {
                Text(emoji)
                    .font(.system(size: 18))
            } else {
                Text(String(row.title.prefix(1)))
                    .font(.headline)
                    .foregroundStyle(BankingTheme.secondary)
            }
        }
        .frame(width: 32, height: 32)
        .accessibilityHidden(true)
    }

    private func changeColor(for amount: Double) -> Color {
        if amount > 0 { return BankingTheme.green }
        if amount < 0 { return BankingTheme.danger }
        return BankingTheme.secondary
    }

    private func bankRow(_ account: BankingAccount) -> AccountSummaryRow {
        let balance = store.snapshot?.balance(for: account)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        return AccountSummaryRow(
            id: account.id,
            title: account.displayName,
            subtitle: "Robinhood",
            logoAssetName: "BankingFeather",
            balance: balance,
            showsChange: false,
            footnotes: [],
            openTarget: account.openTarget
        )
    }

    private func investmentRow(_ account: BrokerageAccount) -> AccountSummaryRow {
        let balance = store.snapshot?.brokerageBalance(for: account)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        return AccountSummaryRow(
            id: account.id,
            title: account.displayName,
            subtitle: account.institutionLabel,
            logoAssetName: account.logoAssetName,
            balance: balance,
            showsChange: true,
            footnotes: [],
            openTarget: account.openTarget
        )
    }

    private func retirementRow(_ account: RetirementAccount) -> AccountSummaryRow {
        let balance = store.snapshot?.retirementBalance(for: account)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        return AccountSummaryRow(
            id: account.id,
            title: account.displayName,
            subtitle: account.institutionLabel,
            logoAssetName: account.logoAssetName,
            balance: balance,
            showsChange: true,
            footnotes: [],
            openTarget: account.openTarget
        )
    }

    private func loanRow(_ account: LoanAccount) -> AccountSummaryRow {
        let balance = store.snapshot?.loanBalance(for: account)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        return AccountSummaryRow(
            id: account.id,
            title: account.displayName,
            subtitle: account.institutionLabel,
            logoAssetName: account.logoAssetName,
            systemImageName: account.systemImageName,
            emojiIcon: account.emojiIcon,
            balance: balance,
            showsChange: false,
            footnotes: [],
            openTarget: account.openTarget
        )
    }

    private var platinumRow: AccountSummaryRow {
        let balance = store.snapshot?.platinum
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        var footnotes: [String] = []
        if !balance.isMissing, let available = balance.availableCredit {
            footnotes.append("\(SnapshotFormatting.currency(available, hidden: valuesHidden)) available")
        }
        if !balance.isMissing, let pendingTotal = store.snapshot?.pendingTransactionTotal(for: .platinum) {
            footnotes.append("\(SnapshotFormatting.signedCurrency(pendingTotal, hidden: valuesHidden)) pending")
        }
        return AccountSummaryRow(
            id: BankingAccount.platinum.id,
            title: BankingAccount.platinum.displayName,
            subtitle: "Robinhood",
            logoAssetName: "BankingFeather",
            balance: balance,
            showsChange: false,
            footnotes: footnotes,
            openTarget: BankingAccount.platinum.openTarget
        )
    }

    private var lowesRow: AccountSummaryRow {
        let balance = store.snapshot?.creditCardBalance(for: .lowesSynchrony)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        return AccountSummaryRow(
            id: LoansWidgetRow.lowesCard.id,
            title: LoansWidgetRow.lowesCard.displayName,
            subtitle: LoansWidgetRow.lowesCard.institutionLabel,
            logoAssetName: "LowesLogo",
            balance: balance,
            showsChange: false,
            footnotes: [],
            openTarget: LoansWidgetRow.lowesCard.openTarget
        )
    }

    private func capitalOneRow(_ account: CreditCardAccount, balance: AccountBalance) -> AccountSummaryRow {
        AccountSummaryRow(
            id: account.id,
            title: account.displayName,
            subtitle: "Capital One",
            systemImageName: "creditcard.fill",
            balance: balance,
            showsChange: false,
            footnotes: [],
            openTarget: nil
        )
    }
}

private struct AccountSummaryRow: Identifiable {
    var id: String
    var title: String
    var subtitle: String
    var logoAssetName: String? = nil
    var systemImageName: String? = nil
    var emojiIcon: String? = nil
    var balance: AccountBalance
    var showsChange: Bool
    var footnotes: [String]
    var openTarget: AccountOpenTarget?

    var missing: Bool { balance.isMissing }
}
