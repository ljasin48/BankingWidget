import UIKit

/// Opens a third-party app (or HTTPS fallback) after a widget hop into Banking.
enum ExternalAppOpener {
    @MainActor
    static func open(target: AccountOpenTarget) {
        let fallback = AccountOpenURLs.fallbackHTTPSURL(for: target)
        if let preferred = AccountOpenURLs.preferredSchemeURL(for: target),
           UIApplication.shared.canOpenURL(preferred) {
            UIApplication.shared.open(preferred, options: [:]) { success in
                if !success {
                    UIApplication.shared.open(fallback)
                }
            }
            return
        }
        UIApplication.shared.open(fallback)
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
