import UIKit

/// Opens a third-party app (or HTTPS fallback) after a widget hop into Banking.
enum ExternalAppOpener {
    @MainActor
    static func open(target: AccountOpenTarget) {
        let fallback = AccountOpenURLs.fallbackHTTPSURL(for: target)
        if let universal = AccountOpenURLs.universalLinkURL(for: target) {
            open(universal, options: [.universalLinksOnly: true], fallback: fallback)
        } else if let preferred = AccountOpenURLs.preferredSchemeURL(for: target) {
            open(preferred, options: [:], fallback: fallback)
        } else {
            UIApplication.shared.open(fallback)
        }
    }

    @MainActor
    private static func open(_ url: URL, options: [UIApplication.OpenExternalURLOptionsKey: Any], fallback: URL) {
        UIApplication.shared.open(url, options: options) { success in
            if !success {
                UIApplication.shared.open(fallback)
            }
        }
    }

    @MainActor
    static func handleBankingURL(_ url: URL, fetch: @escaping () async -> Void) {
        guard url.scheme == AccountOpenURLs.bankingScheme else { return }
        let host = url.host?.lowercased()
        if host == AccountOpenURLs.openHost,
           let target = AccountOpenURLs.target(fromHopURL: url) {
            open(target: target)
            return
        }
        // `robinhoodbanking://fetch` and any other banking URL still refresh.
        Task { await fetch() }
    }
}
