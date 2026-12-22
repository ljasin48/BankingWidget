import Foundation

/// Destinations opened when a widget row is tapped.
/// WidgetKit always activates Banking first; Banking then forwards to the preferred
/// scheme (if installed) or the HTTPS fallback.
enum AccountOpenTarget: String, CaseIterable, Identifiable {
    case robinhood
    case robinhoodBanking
    case robinhoodCreditCard
    case fidelity
    case fidelityNetBenefits
    case dollarBank
    case ally
    case nbt
    case venmo
    case synchronyLowes

    var id: String { rawValue }
}

enum AccountOpenURLs {
    static let bankingScheme = "robinhoodbanking"
    static let openHost = "open"
    static let fetchHost = "fetch"

    /// Widget `Link` destination: `robinhoodbanking://open?app=<target>`.
    static func hopURL(for target: AccountOpenTarget) -> URL {
        var components = URLComponents()
        components.scheme = bankingScheme
        components.host = openHost
        components.queryItems = [URLQueryItem(name: "app", value: target.rawValue)]
        return components.url!
    }

    static func target(fromHopURL url: URL) -> AccountOpenTarget? {
        guard url.scheme == bankingScheme else { return nil }
        let host = url.host?.lowercased()
        guard host == openHost else { return nil }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        guard let raw = items?.first(where: { $0.name == "app" })?.value else { return nil }
        return AccountOpenTarget(rawValue: raw)
    }

    /// Preferred custom scheme when known; nil means use HTTPS only.
    static func preferredSchemeURL(for target: AccountOpenTarget) -> URL? {
        switch target {
        case .robinhood:
            return URL(string: "robinhood://")
        case .fidelity, .fidelityNetBenefits:
            // Bare `fidelity://` cold-launches the app to a blank screen.
            return URL(string: "fidelity://home")
        case .venmo:
            return URL(string: "venmo://")
        case .dollarBank:
            return URL(string: "dollarbankmobile://")
        case .ally:
            return URL(string: "ally://")
        case .nbt:
            return URL(string: "com.nbtbank.ACIMobile://")
        case .synchronyLowes:
            return URL(string: "mysynchrony://")
        case .robinhoodBanking, .robinhoodCreditCard:
            return nil
        }
    }

    /// Universal links claimed by an app in its domain's apple-app-site-association.
    /// Robinhood Banking (`com.robinhood.release.Money`) has no public custom scheme.
    static func universalLinkURL(for target: AccountOpenTarget) -> URL? {
        switch target {
        case .robinhoodBanking:
            return URL(string: "https://robinhood.com/banking/app")
        case .robinhoodCreditCard:
            return URL(string: "https://robinhood.com/creditcard/app")
        default:
            return nil
        }
    }

    static func fallbackHTTPSURL(for target: AccountOpenTarget) -> URL {
        switch target {
        case .robinhood:
            return URL(string: "https://robinhood.com/")!
        case .robinhoodBanking:
            return URL(string: "https://robinhood.com/banking/app")!
        case .robinhoodCreditCard:
            return URL(string: "https://robinhood.com/creditcard/app")!
        case .fidelity:
            return URL(string: "https://www.fidelity.com/")!
        case .fidelityNetBenefits:
            return URL(string: "https://nb.fidelity.com/")!
        case .dollarBank:
            return URL(string: "https://www.dollarbank.com/")!
        case .ally:
            return URL(string: "https://www.ally.com/auto/")!
        case .nbt:
            return URL(string: "https://www.nbt.bank/")!
        case .venmo:
            return URL(string: "https://venmo.com/")!
        case .synchronyLowes:
            return URL(string: "https://www.synchrony.com/partner/lowes")!
        }
    }
}

extension BankingAccount {
    var openTarget: AccountOpenTarget {
        switch self {
        case .checking, .savings: .robinhoodBanking
        case .platinum: .robinhoodCreditCard
        }
    }
    var openHopURL: URL { AccountOpenURLs.hopURL(for: openTarget) }
}

extension BrokerageAccount {
    var openTarget: AccountOpenTarget {
        switch self {
        case .stonks, .grokBot: .robinhood
        case .fidelityHsa: .fidelity
        }
    }

    var openHopURL: URL { AccountOpenURLs.hopURL(for: openTarget) }
}

extension RetirementAccount {
    var openTarget: AccountOpenTarget {
        switch self {
        case .amazon401k: .fidelityNetBenefits
        case .rothIra, .traditionalIra: .robinhood
        }
    }

    var openHopURL: URL { AccountOpenURLs.hopURL(for: openTarget) }
}

extension LoanAccount {
    var openTarget: AccountOpenTarget {
        switch self {
        case .dollarBankMortgage: .dollarBank
        case .nbtSolarLoan: .nbt
        case .allyModelYLease: .ally
        case .chaletLoan: .venmo
        }
    }

    var openHopURL: URL { AccountOpenURLs.hopURL(for: openTarget) }
}

extension LoansWidgetRow {
    var openTarget: AccountOpenTarget {
        switch self {
        case .loan(let account): account.openTarget
        case .lowesCard: .synchronyLowes
        }
    }

    var openHopURL: URL { AccountOpenURLs.hopURL(for: openTarget) }
}
