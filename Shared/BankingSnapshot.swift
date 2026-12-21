import Foundation

enum BankingAccount: String, Codable, CaseIterable, Identifiable {
    case checking
    case savings
    case platinum

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .checking: "Checking"
        case .savings: "Savings"
        case .platinum: "Platinum Card"
        }
    }

    var widgetSectionTitle: String {
        switch self {
        case .checking: "CHECKING"
        case .savings: "SAVINGS"
        case .platinum: "Platinum Card"
        }
    }

    var largeWidgetOrder: Int {
        switch self {
        case .savings: 0
        case .checking: 1
        case .platinum: 2
        }
    }
}

struct AccountBalance: Codable, Equatable {
    var balance: Double?
    var availableCredit: Double?
    var sourceStatus: String?

    var isMissing: Bool {
        if let sourceStatus, sourceStatus.lowercased() == "missing" {
            return true
        }
        return balance == nil
    }
}

struct BankingTransaction: Codable, Equatable, Identifiable {
    var id: String
    var date: Date
    var merchant: String
    var amount: Double
    var account: BankingAccount
    var pending: Bool

    init(
        id: String = UUID().uuidString,
        date: Date,
        merchant: String,
        amount: Double,
        account: BankingAccount,
        pending: Bool = false
    ) {
        self.id = id
        self.date = date
        self.merchant = merchant
        self.amount = amount
        self.account = account
        self.pending = pending
    }

    enum CodingKeys: String, CodingKey {
        case id, date, merchant, amount, account, pending
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        if let dateString = try? container.decode(String.self, forKey: .date) {
            date = SnapshotDateParser.parse(dateString) ?? Date()
        } else {
            date = try container.decode(Date.self, forKey: .date)
        }
        merchant = try container.decode(String.self, forKey: .merchant)
        amount = try container.decode(Double.self, forKey: .amount)
        let accountRaw = try container.decode(String.self, forKey: .account).lowercased()
        account = BankingAccount(rawValue: accountRaw) ?? .checking
        pending = try container.decodeIfPresent(Bool.self, forKey: .pending) ?? false
    }
}

struct BankingSnapshot: Codable, Equatable {
    var updatedAt: Date
    var checking: AccountBalance
    var savings: AccountBalance
    var platinum: AccountBalance
    var transactions: [BankingTransaction]
    var status: String?
    var error: String?

    enum CodingKeys: String, CodingKey {
        case updatedAt, checking, savings, platinum, transactions, status, error
    }

    init(
        updatedAt: Date,
        checking: AccountBalance,
        savings: AccountBalance,
        platinum: AccountBalance,
        transactions: [BankingTransaction],
        status: String? = "ok",
        error: String? = nil
    ) {
        self.updatedAt = updatedAt
        self.checking = checking
        self.savings = savings
        self.platinum = platinum
        self.transactions = transactions
        self.status = status
        self.error = error
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let updated = try? container.decode(String.self, forKey: .updatedAt) {
            updatedAt = SnapshotDateParser.parse(updated) ?? Date()
        } else {
            updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        }
        checking = try container.decodeIfPresent(AccountBalance.self, forKey: .checking) ?? AccountBalance(balance: nil)
        savings = try container.decodeIfPresent(AccountBalance.self, forKey: .savings) ?? AccountBalance(balance: nil)
        platinum = try container.decodeIfPresent(AccountBalance.self, forKey: .platinum) ?? AccountBalance(balance: nil, sourceStatus: "missing")
        transactions = try container.decodeIfPresent([BankingTransaction].self, forKey: .transactions) ?? []
        status = try container.decodeIfPresent(String.self, forKey: .status)
        error = try container.decodeIfPresent(String.self, forKey: .error)
    }

    func balance(for account: BankingAccount) -> AccountBalance {
        switch account {
        case .checking: checking
        case .savings: savings
        case .platinum: platinum
        }
    }

    func latestTransaction(for account: BankingAccount) -> BankingTransaction? {
        transactions
            .filter { $0.account == account }
            .sorted { $0.date > $1.date }
            .first
    }

    /// Sum of pending transaction amounts already stored on this snapshot.
    /// Returns nil when the account source is missing so the UI does not invent a total.
    func pendingTransactionTotal(for account: BankingAccount) -> Double? {
        if balance(for: account).isMissing {
            return nil
        }
        return transactions
            .filter { $0.account == account && $0.pending }
            .reduce(0) { $0 + $1.amount }
    }

    var missingAccounts: [BankingAccount] {
        BankingAccount.allCases.filter { balance(for: $0).isMissing }
    }

    var isPartial: Bool {
        if let status, ["partial", "missing"].contains(status.lowercased()) {
            return true
        }
        return !missingAccounts.isEmpty
    }
}

struct CachedBankingState: Codable, Equatable {
    var snapshot: BankingSnapshot?
    var lastGoodSnapshot: BankingSnapshot?
    var lastFetchError: String?
    var lastFetchFailedAt: Date?
    var lastFetchWasOffline: Bool
    var usingSampleData: Bool
    var previewState: SnapshotPreviewState

    static let empty = CachedBankingState(
        snapshot: nil,
        lastGoodSnapshot: nil,
        lastFetchError: nil,
        lastFetchFailedAt: nil,
        lastFetchWasOffline: false,
        usingSampleData: false,
        previewState: .automatic
    )

    var displaySnapshot: BankingSnapshot? {
        snapshot ?? lastGoodSnapshot
    }
}

enum SnapshotPreviewState: String, Codable, CaseIterable, Identifiable {
    case automatic
    case updated
    case stale
    case error
    case offline
    case missingSource

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: "Automatic"
        case .updated: "Updated"
        case .stale: "Stale"
        case .error: "Error"
        case .offline: "Offline"
        case .missingSource: "Missing source"
        }
    }
}

enum SnapshotPresentation: Equatable {
    case setup
    case updated
    case stale
    case error
    case offline
    case missingSource
    case refreshing

    var badgeTitle: String {
        switch self {
        case .setup: "SETUP"
        case .updated, .refreshing: "UPDATED"
        case .stale: "STALE"
        case .error: "ERROR"
        case .offline: "CACHED"
        case .missingSource: "PARTIAL"
        }
    }
}

enum SnapshotDateParser {
    static func parse(_ raw: String) -> Date? {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: raw) { return date }
        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: raw) { return date }
        let fallback = DateFormatter()
        fallback.locale = Locale(identifier: "en_US_POSIX")
        fallback.timeZone = TimeZone(identifier: "America/New_York")
        fallback.dateFormat = "yyyy-MM-dd"
        return fallback.date(from: raw)
    }

    static func encode(_ date: Date) -> String {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        return iso.string(from: date)
    }
}
