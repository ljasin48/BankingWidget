import Foundation

enum SampleSnapshot {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .current
        return calendar
    }

    static func make(now: Date = Date(), stale: Bool = false, missingPlatinum: Bool = false) -> BankingSnapshot {
        let calendar = calendar
        let today = calendar.startOfDay(for: now)
        let updatedAt: Date
        if stale {
            let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: today) ?? now
            updatedAt = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: twoDaysAgo) ?? twoDaysAgo
        } else {
            updatedAt = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: today) ?? now
        }

        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: today) ?? today
        let dec15 = calendar.date(from: DateComponents(year: calendar.component(.year, from: now), month: 12, day: 15)) ?? twoDaysAgo
        let activityDay = stale ? twoDaysAgo : today

        let transactions: [BankingTransaction] = [
            BankingTransaction(id: "txn-whole-foods", date: activityDay, merchant: "Whole Foods", amount: -86.42, account: .checking),
            BankingTransaction(id: "txn-shell", date: activityDay, merchant: "Shell", amount: -48.10, account: .platinum, pending: !stale),
            BankingTransaction(id: "txn-to-savings", date: stale ? twoDaysAgo : yesterday, merchant: "To Savings", amount: -200.00, account: .checking),
            BankingTransaction(id: "txn-paycheck", date: twoDaysAgo, merchant: "Paycheck", amount: 3200.00, account: .checking),
            BankingTransaction(id: "txn-interest", date: dec15, merchant: "Interest", amount: 12.44, account: .savings),
        ]

        return BankingSnapshot(
            updatedAt: updatedAt,
            checking: AccountBalance(balance: 2418.32, sourceStatus: "ok"),
            savings: AccountBalance(balance: 8750.00, sourceStatus: "ok"),
            platinum: missingPlatinum
                ? AccountBalance(balance: nil, availableCredit: nil, sourceStatus: "missing")
                : AccountBalance(balance: 412.18, availableCredit: 4587.82, sourceStatus: "ok"),
            transactions: missingPlatinum ? transactions.filter { $0.account != .platinum } : transactions,
            brokerage: BrokerageBalances.missing,
            retirement: RetirementBalances.missing,
            loans: LoanBalances.missing,
            status: missingPlatinum ? "partial" : "ok",
            error: missingPlatinum ? "Platinum source was missing." : nil
        )
    }
}
