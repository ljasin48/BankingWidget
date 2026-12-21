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

enum SnapshotCadence: String, Codable, Equatable {
    case live
    case monthly
}

enum SnapshotSourceKind: String, Codable, Equatable {
    case connector
    case plaid
    case browser
    case manual
}

/// How a balance change was measured.
/// - day: market/day change from the connector
/// - snapshot: change versus the previous stored snapshot
enum SnapshotChangeBasis: String, Codable, Equatable {
    case day
    case snapshot
}

struct AccountBalance: Codable, Equatable {
    var balance: Double?
    var availableCredit: Double?
    var creditLimit: Double?
    var statementBalance: Double?
    var interestRate: Double?
    var monthlyPayment: Double?
    var remainingPayments: Double?
    var escrowBalance: Double?
    var nextDueDate: String?
    var maturityDate: String?
    /// Dollar change for this balance. Positive is a gain.
    var changeAmount: Double?
    /// Percentage-point change. `1.25` means +1.25%, not a 0.0125 decimal fraction.
    var changePercent: Double?
    var changeBasis: SnapshotChangeBasis?
    var sourceStatus: String?
    var source: SnapshotSourceKind?
    var cadence: SnapshotCadence?
    var asOf: Date?

    var isMissing: Bool {
        if let sourceStatus, sourceStatus.lowercased() == "missing" {
            return true
        }
        return balance == nil
    }

    enum CodingKeys: String, CodingKey {
        case balance, availableCredit, creditLimit, statementBalance
        case interestRate, monthlyPayment, remainingPayments, escrowBalance
        case nextDueDate, maturityDate, changeAmount, changePercent, changeBasis
        case sourceStatus, source, cadence, asOf
    }

    init(
        balance: Double? = nil,
        availableCredit: Double? = nil,
        creditLimit: Double? = nil,
        statementBalance: Double? = nil,
        interestRate: Double? = nil,
        monthlyPayment: Double? = nil,
        remainingPayments: Double? = nil,
        escrowBalance: Double? = nil,
        nextDueDate: String? = nil,
        maturityDate: String? = nil,
        changeAmount: Double? = nil,
        changePercent: Double? = nil,
        changeBasis: SnapshotChangeBasis? = nil,
        sourceStatus: String? = nil,
        source: SnapshotSourceKind? = nil,
        cadence: SnapshotCadence? = nil,
        asOf: Date? = nil
    ) {
        self.balance = balance
        self.availableCredit = availableCredit
        self.creditLimit = creditLimit
        self.statementBalance = statementBalance
        self.interestRate = interestRate
        self.monthlyPayment = monthlyPayment
        self.remainingPayments = remainingPayments
        self.escrowBalance = escrowBalance
        self.nextDueDate = nextDueDate
        self.maturityDate = maturityDate
        self.changeAmount = changeAmount
        self.changePercent = changePercent
        self.changeBasis = changeBasis
        self.sourceStatus = sourceStatus
        self.source = source
        self.cadence = cadence
        self.asOf = asOf
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        balance = try container.decodeIfPresent(Double.self, forKey: .balance)
        availableCredit = try container.decodeIfPresent(Double.self, forKey: .availableCredit)
        creditLimit = try container.decodeIfPresent(Double.self, forKey: .creditLimit)
        statementBalance = try container.decodeIfPresent(Double.self, forKey: .statementBalance)
        interestRate = try container.decodeIfPresent(Double.self, forKey: .interestRate)
        monthlyPayment = try container.decodeIfPresent(Double.self, forKey: .monthlyPayment)
        remainingPayments = try container.decodeIfPresent(Double.self, forKey: .remainingPayments)
        escrowBalance = try container.decodeIfPresent(Double.self, forKey: .escrowBalance)
        nextDueDate = try container.decodeIfPresent(String.self, forKey: .nextDueDate)
        maturityDate = try container.decodeIfPresent(String.self, forKey: .maturityDate)
        changeAmount = try container.decodeIfPresent(Double.self, forKey: .changeAmount)
        changePercent = try container.decodeIfPresent(Double.self, forKey: .changePercent)
        if let raw = try container.decodeIfPresent(String.self, forKey: .changeBasis) {
            changeBasis = SnapshotChangeBasis(rawValue: raw)
        } else {
            changeBasis = nil
        }
        sourceStatus = try container.decodeIfPresent(String.self, forKey: .sourceStatus)
        if let raw = try container.decodeIfPresent(String.self, forKey: .source) {
            source = SnapshotSourceKind(rawValue: raw)
        } else {
            source = nil
        }
        if let raw = try container.decodeIfPresent(String.self, forKey: .cadence) {
            cadence = SnapshotCadence(rawValue: raw)
        } else {
            cadence = nil
        }
        if let asOfString = try? container.decode(String.self, forKey: .asOf) {
            asOf = SnapshotDateParser.parse(asOfString)
        } else {
            asOf = try container.decodeIfPresent(Date.self, forKey: .asOf)
        }
    }
}

enum BrokerageAccount: String, Codable, CaseIterable, Identifiable {
    case stonks
    case grokBot
    case fidelityHsa

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .stonks: "Stonks"
        case .grokBot: "Grok Bot"
        case .fidelityHsa: "HSA"
        }
    }

    var institutionLabel: String {
        switch self {
        case .stonks, .grokBot: "Robinhood"
        case .fidelityHsa: "Fidelity"
        }
    }

    var logoAssetName: String {
        switch self {
        case .stonks, .grokBot: "BankingFeather"
        case .fidelityHsa: "FidelityLogo"
        }
    }
}

struct BrokerageBalances: Codable, Equatable {
    var stonks: AccountBalance
    var grokBot: AccountBalance
    var fidelityHsa: AccountBalance

    static let missing = BrokerageBalances(
        stonks: AccountBalance(balance: nil, sourceStatus: "missing"),
        grokBot: AccountBalance(balance: nil, sourceStatus: "missing"),
        fidelityHsa: AccountBalance(balance: nil, sourceStatus: "missing")
    )

    enum CodingKeys: String, CodingKey {
        case stonks, grokBot, fidelityHsa
    }

    init(stonks: AccountBalance, grokBot: AccountBalance, fidelityHsa: AccountBalance) {
        self.stonks = stonks
        self.grokBot = grokBot
        self.fidelityHsa = fidelityHsa
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        stonks = try container.decodeIfPresent(AccountBalance.self, forKey: .stonks)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        grokBot = try container.decodeIfPresent(AccountBalance.self, forKey: .grokBot)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        fidelityHsa = try container.decodeIfPresent(AccountBalance.self, forKey: .fidelityHsa)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
    }

    func balance(for account: BrokerageAccount) -> AccountBalance {
        switch account {
        case .stonks: stonks
        case .grokBot: grokBot
        case .fidelityHsa: fidelityHsa
        }
    }

    var missingAccounts: [BrokerageAccount] {
        BrokerageAccount.allCases.filter { balance(for: $0).isMissing }
    }
}

enum RetirementAccount: String, Codable, CaseIterable, Identifiable {
    case amazon401k
    case rothIra
    case traditionalIra

    var id: String { rawValue }

    /// Accounts shown on the large Retirement widget.
    static var widgetAccounts: [RetirementAccount] { [.amazon401k, .rothIra] }

    var displayName: String {
        switch self {
        case .amazon401k: "Amazon 401k"
        case .rothIra: "Roth IRA"
        case .traditionalIra: "Traditional IRA"
        }
    }

    var institutionLabel: String {
        switch self {
        case .amazon401k: "Fidelity"
        case .rothIra, .traditionalIra: "Robinhood"
        }
    }

    var logoAssetName: String {
        switch self {
        case .amazon401k: "FidelityLogo"
        case .rothIra, .traditionalIra: "BankingFeather"
        }
    }
}

struct RetirementBalances: Codable, Equatable {
    var cadence: SnapshotCadence
    var updatedAt: Date?
    var source: SnapshotSourceKind?
    var amazon401k: AccountBalance
    var rothIra: AccountBalance
    var traditionalIra: AccountBalance

    enum CodingKeys: String, CodingKey {
        case cadence, updatedAt, asOf, source, amazon401k, rothIra, traditionalIra
    }

    init(
        cadence: SnapshotCadence = .live,
        updatedAt: Date? = nil,
        source: SnapshotSourceKind? = nil,
        amazon401k: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing"),
        rothIra: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing"),
        traditionalIra: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing")
    ) {
        self.cadence = cadence
        self.updatedAt = updatedAt
        self.source = source
        self.amazon401k = amazon401k
        self.rothIra = rothIra
        self.traditionalIra = traditionalIra
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let raw = try container.decodeIfPresent(String.self, forKey: .cadence),
           let parsed = SnapshotCadence(rawValue: raw) {
            cadence = parsed
        } else {
            cadence = .live
        }
        if let updated = try? container.decode(String.self, forKey: .updatedAt) {
            updatedAt = SnapshotDateParser.parse(updated)
        } else if let asOf = try? container.decode(String.self, forKey: .asOf) {
            updatedAt = SnapshotDateParser.parse(asOf)
        } else {
            updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
        }
        if let raw = try container.decodeIfPresent(String.self, forKey: .source) {
            source = SnapshotSourceKind(rawValue: raw)
        } else {
            source = nil
        }
        amazon401k = try container.decodeIfPresent(AccountBalance.self, forKey: .amazon401k)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        rothIra = try container.decodeIfPresent(AccountBalance.self, forKey: .rothIra)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        traditionalIra = try container.decodeIfPresent(AccountBalance.self, forKey: .traditionalIra)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(cadence, forKey: .cadence)
        if let updatedAt {
            try container.encode(SnapshotDateParser.encode(updatedAt), forKey: .updatedAt)
        }
        try container.encodeIfPresent(source, forKey: .source)
        try container.encode(amazon401k, forKey: .amazon401k)
        try container.encode(rothIra, forKey: .rothIra)
        try container.encode(traditionalIra, forKey: .traditionalIra)
    }

    func balance(for account: RetirementAccount) -> AccountBalance {
        switch account {
        case .amazon401k: amazon401k
        case .rothIra: rothIra
        case .traditionalIra: traditionalIra
        }
    }

    static let missing = RetirementBalances(
        amazon401k: AccountBalance(balance: nil, sourceStatus: "missing"),
        rothIra: AccountBalance(balance: nil, sourceStatus: "missing"),
        traditionalIra: AccountBalance(balance: nil, sourceStatus: "missing")
    )

    var missingWidgetAccounts: [RetirementAccount] {
        RetirementAccount.widgetAccounts.filter { balance(for: $0).isMissing }
    }
}

enum CreditCardAccount: String, Codable, CaseIterable, Identifiable {
    case lowesSynchrony
    case capitalOneQuicksilver
    case capitalOneSavor
    case capitalOneVentureX

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lowesSynchrony: "MyLowe's Rewards"
        case .capitalOneQuicksilver: "Quicksilver"
        case .capitalOneSavor: "Savor"
        case .capitalOneVentureX: "Venture X"
        }
    }
}

struct CreditCardBalances: Codable, Equatable {
    var cadence: SnapshotCadence
    var updatedAt: Date?
    var source: SnapshotSourceKind?
    var lowesSynchrony: AccountBalance
    var capitalOneQuicksilver: AccountBalance
    var capitalOneSavor: AccountBalance
    var capitalOneVentureX: AccountBalance

    enum CodingKeys: String, CodingKey {
        case cadence, updatedAt, asOf, source
        case lowesSynchrony, capitalOneQuicksilver, capitalOneSavor, capitalOneVentureX
    }

    init(
        cadence: SnapshotCadence = .live,
        updatedAt: Date? = nil,
        source: SnapshotSourceKind? = nil,
        lowesSynchrony: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing"),
        capitalOneQuicksilver: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing"),
        capitalOneSavor: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing"),
        capitalOneVentureX: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing")
    ) {
        self.cadence = cadence
        self.updatedAt = updatedAt
        self.source = source
        self.lowesSynchrony = lowesSynchrony
        self.capitalOneQuicksilver = capitalOneQuicksilver
        self.capitalOneSavor = capitalOneSavor
        self.capitalOneVentureX = capitalOneVentureX
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let raw = try container.decodeIfPresent(String.self, forKey: .cadence),
           let parsed = SnapshotCadence(rawValue: raw) {
            cadence = parsed
        } else {
            cadence = .live
        }
        if let updated = try? container.decode(String.self, forKey: .updatedAt) {
            updatedAt = SnapshotDateParser.parse(updated)
        } else if let asOf = try? container.decode(String.self, forKey: .asOf) {
            updatedAt = SnapshotDateParser.parse(asOf)
        } else {
            updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
        }
        if let raw = try container.decodeIfPresent(String.self, forKey: .source) {
            source = SnapshotSourceKind(rawValue: raw)
        } else {
            source = nil
        }
        lowesSynchrony = try container.decodeIfPresent(AccountBalance.self, forKey: .lowesSynchrony)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        capitalOneQuicksilver = try container.decodeIfPresent(AccountBalance.self, forKey: .capitalOneQuicksilver)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        capitalOneSavor = try container.decodeIfPresent(AccountBalance.self, forKey: .capitalOneSavor)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        capitalOneVentureX = try container.decodeIfPresent(AccountBalance.self, forKey: .capitalOneVentureX)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(cadence, forKey: .cadence)
        if let updatedAt {
            try container.encode(SnapshotDateParser.encode(updatedAt), forKey: .updatedAt)
        }
        try container.encodeIfPresent(source, forKey: .source)
        try container.encode(lowesSynchrony, forKey: .lowesSynchrony)
        try container.encode(capitalOneQuicksilver, forKey: .capitalOneQuicksilver)
        try container.encode(capitalOneSavor, forKey: .capitalOneSavor)
        try container.encode(capitalOneVentureX, forKey: .capitalOneVentureX)
    }

    func balance(for account: CreditCardAccount) -> AccountBalance {
        switch account {
        case .lowesSynchrony: lowesSynchrony
        case .capitalOneQuicksilver: capitalOneQuicksilver
        case .capitalOneSavor: capitalOneSavor
        case .capitalOneVentureX: capitalOneVentureX
        }
    }
}

enum LoanAccount: String, Codable, CaseIterable, Identifiable {
    case dollarBankMortgage
    case nbtSolarLoan
    case allyModelYLease
    case chaletLoan

    var id: String { rawValue }

    /// Accounts shown on the large Loans widget, in display order.
    static var widgetAccounts: [LoanAccount] {
        [.dollarBankMortgage, .allyModelYLease, .nbtSolarLoan, .chaletLoan]
    }

    var displayName: String {
        switch self {
        case .dollarBankMortgage: "Mortgage"
        case .nbtSolarLoan: "Solar Loan"
        case .allyModelYLease: "Ally Auto"
        case .chaletLoan: "Chalet Loan"
        }
    }

    var institutionLabel: String {
        switch self {
        case .dollarBankMortgage: "Dollar Bank"
        case .nbtSolarLoan: "NBT Bank"
        case .allyModelYLease: "Ally"
        case .chaletLoan: "Personal"
        }
    }

    /// Asset catalog name when a real logo is available.
    var logoAssetName: String? {
        switch self {
        case .dollarBankMortgage: "DollarBankLogo"
        case .allyModelYLease: "AllyLogo"
        case .nbtSolarLoan, .chaletLoan: nil
        }
    }

    /// SF Symbol used when no logo asset is available (NBT solar).
    var systemImageName: String? {
        switch self {
        case .nbtSolarLoan: "sun.max.fill"
        case .chaletLoan, .dollarBankMortgage, .allyModelYLease: nil
        }
    }

    /// Emoji icon when neither logo asset nor SF Symbol applies (Chalet house).
    var emojiIcon: String? {
        switch self {
        case .chaletLoan: "🏠"
        case .dollarBankMortgage, .nbtSolarLoan, .allyModelYLease: nil
        }
    }
}

struct LoanBalances: Codable, Equatable {
    var cadence: SnapshotCadence
    var updatedAt: Date
    var source: SnapshotSourceKind?
    var dollarBankMortgage: AccountBalance
    var nbtSolarLoan: AccountBalance
    var allyModelYLease: AccountBalance
    var chaletLoan: AccountBalance

    enum CodingKeys: String, CodingKey {
        case cadence, updatedAt, asOf, source
        case dollarBankMortgage, nbtSolarLoan, allyModelYLease, chaletLoan
    }

    init(
        cadence: SnapshotCadence = .monthly,
        updatedAt: Date,
        source: SnapshotSourceKind? = nil,
        dollarBankMortgage: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing"),
        nbtSolarLoan: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing"),
        allyModelYLease: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing"),
        chaletLoan: AccountBalance = AccountBalance(balance: nil, sourceStatus: "missing")
    ) {
        self.cadence = cadence
        self.updatedAt = updatedAt
        self.source = source
        self.dollarBankMortgage = dollarBankMortgage
        self.nbtSolarLoan = nbtSolarLoan
        self.allyModelYLease = allyModelYLease
        self.chaletLoan = chaletLoan
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let raw = try container.decodeIfPresent(String.self, forKey: .cadence),
           let parsed = SnapshotCadence(rawValue: raw) {
            cadence = parsed
        } else {
            cadence = .monthly
        }
        if let updated = try? container.decode(String.self, forKey: .updatedAt) {
            updatedAt = SnapshotDateParser.parse(updated) ?? Date()
        } else if let asOf = try? container.decode(String.self, forKey: .asOf) {
            updatedAt = SnapshotDateParser.parse(asOf) ?? Date()
        } else if let date = try container.decodeIfPresent(Date.self, forKey: .updatedAt) {
            updatedAt = date
        } else {
            updatedAt = Date()
        }
        if let raw = try container.decodeIfPresent(String.self, forKey: .source) {
            source = SnapshotSourceKind(rawValue: raw)
        } else {
            source = nil
        }
        dollarBankMortgage = try container.decodeIfPresent(AccountBalance.self, forKey: .dollarBankMortgage)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        nbtSolarLoan = try container.decodeIfPresent(AccountBalance.self, forKey: .nbtSolarLoan)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        allyModelYLease = try container.decodeIfPresent(AccountBalance.self, forKey: .allyModelYLease)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
        chaletLoan = try container.decodeIfPresent(AccountBalance.self, forKey: .chaletLoan)
            ?? AccountBalance(balance: nil, sourceStatus: "missing")
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(cadence, forKey: .cadence)
        try container.encode(SnapshotDateParser.encode(updatedAt), forKey: .updatedAt)
        try container.encodeIfPresent(source, forKey: .source)
        try container.encode(dollarBankMortgage, forKey: .dollarBankMortgage)
        try container.encode(nbtSolarLoan, forKey: .nbtSolarLoan)
        try container.encode(allyModelYLease, forKey: .allyModelYLease)
        try container.encode(chaletLoan, forKey: .chaletLoan)
    }

    func balance(for account: LoanAccount) -> AccountBalance {
        switch account {
        case .dollarBankMortgage: dollarBankMortgage
        case .nbtSolarLoan: nbtSolarLoan
        case .allyModelYLease: allyModelYLease
        case .chaletLoan: chaletLoan
        }
    }

    static let missing = LoanBalances(
        cadence: .monthly,
        updatedAt: Date(timeIntervalSince1970: 0),
        dollarBankMortgage: AccountBalance(balance: nil, sourceStatus: "missing"),
        nbtSolarLoan: AccountBalance(balance: nil, sourceStatus: "missing"),
        allyModelYLease: AccountBalance(balance: nil, sourceStatus: "missing"),
        chaletLoan: AccountBalance(balance: nil, sourceStatus: "missing")
    )

    var missingWidgetAccounts: [LoanAccount] {
        LoanAccount.widgetAccounts.filter { balance(for: $0).isMissing }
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
    var brokerage: BrokerageBalances?
    var retirement: RetirementBalances?
    var creditCards: CreditCardBalances?
    var loans: LoanBalances?
    var status: String?
    var error: String?

    enum CodingKeys: String, CodingKey {
        case updatedAt, checking, savings, platinum, transactions
        case brokerage, retirement, creditCards, loans, status, error
    }

    init(
        updatedAt: Date,
        checking: AccountBalance,
        savings: AccountBalance,
        platinum: AccountBalance,
        transactions: [BankingTransaction],
        brokerage: BrokerageBalances? = nil,
        retirement: RetirementBalances? = nil,
        creditCards: CreditCardBalances? = nil,
        loans: LoanBalances? = nil,
        status: String? = "ok",
        error: String? = nil
    ) {
        self.updatedAt = updatedAt
        self.checking = checking
        self.savings = savings
        self.platinum = platinum
        self.transactions = transactions
        self.brokerage = brokerage
        self.retirement = retirement
        self.creditCards = creditCards
        self.loans = loans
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
        brokerage = try container.decodeIfPresent(BrokerageBalances.self, forKey: .brokerage)
        retirement = try container.decodeIfPresent(RetirementBalances.self, forKey: .retirement)
        creditCards = try container.decodeIfPresent(CreditCardBalances.self, forKey: .creditCards)
        loans = try container.decodeIfPresent(LoanBalances.self, forKey: .loans)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        error = try container.decodeIfPresent(String.self, forKey: .error)
    }

    func brokerageBalance(for account: BrokerageAccount) -> AccountBalance {
        brokerage?.balance(for: account) ?? AccountBalance(balance: nil, sourceStatus: "missing")
    }

    func retirementBalance(for account: RetirementAccount) -> AccountBalance {
        retirement?.balance(for: account) ?? AccountBalance(balance: nil, sourceStatus: "missing")
    }

    func creditCardBalance(for account: CreditCardAccount) -> AccountBalance {
        creditCards?.balance(for: account) ?? AccountBalance(balance: nil, sourceStatus: "missing")
    }

    func loanBalance(for account: LoanAccount) -> AccountBalance {
        loans?.balance(for: account) ?? AccountBalance(balance: nil, sourceStatus: "missing")
    }

    /// True when any row on the large Loans widget is missing (loans + MyLowe's Card).
    var hasMissingLoansWidgetBalances: Bool {
        if loans == nil || !(loans?.missingWidgetAccounts.isEmpty ?? true) {
            return true
        }
        return creditCardBalance(for: .lowesSynchrony).isMissing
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
