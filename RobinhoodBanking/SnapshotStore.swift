import Combine
import Foundation
import SwiftUI

@MainActor
final class SnapshotStore: ObservableObject {
    @Published var cache: CachedBankingState
    @Published var isConfigured: Bool
    @Published var isRefreshing = false
    @Published var setupError: String?
    @Published var showingSetup = false

    init() {
        KeychainStore.migrateToSharedAccessGroup()
        cache = SnapshotCache.load()
        isConfigured = KeychainStore.isConfigured
        showingSetup = !isConfigured
        NotificationCenter.default.addObserver(
            forName: .bankingSnapshotDidUpdate,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.reloadFromCache()
            }
        }
    }

    var presentation: SnapshotPresentation {
        SnapshotPresentationResolver.presentation(for: cache, isRefreshing: isRefreshing)
    }

    var snapshot: BankingSnapshot? {
        SnapshotPresentationResolver.displaySnapshot(for: cache, presentation: presentation)
    }

    func reloadFromCache() {
        cache = SnapshotCache.load()
        isConfigured = KeychainStore.isConfigured
    }

    func saveSetup(url: String, grokBuildAPIKey: String, bankingRead: String) async {
        setupError = nil
        let trimmedURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedGrokKey = grokBuildAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBankingRead = bankingRead.trimmingCharacters(in: .whitespacesAndNewlines)
        let grokKeyToSave = trimmedGrokKey.isEmpty ? (KeychainStore.grokBuildAPIKey ?? "") : trimmedGrokKey
        let bankingReadToSave = trimmedBankingRead.isEmpty ? (KeychainStore.bankingRead ?? "") : trimmedBankingRead
        guard !trimmedURL.isEmpty, !grokKeyToSave.isEmpty, !bankingReadToSave.isEmpty else {
            setupError = "Enter the snapshot URL, Grok Build API key, and BANKING_READ."
            return
        }
        do {
            try KeychainStore.save(account: KeychainStore.snapshotURLAccount, value: trimmedURL)
            try KeychainStore.save(account: KeychainStore.grokBuildKeyAccount, value: grokKeyToSave)
            try KeychainStore.save(account: KeychainStore.bankingReadAccount, value: bankingReadToSave)
            isConfigured = true
            showingSetup = false
            await fetchLatest()
            SnapshotBackgroundRefresh.schedule()
        } catch {
            setupError = "Could not save the URL and keys in Keychain."
        }
    }

    func fetchLatest() async {
        guard isConfigured else { return }

        isRefreshing = true
        defer { isRefreshing = false }

        _ = await SnapshotSync.fetchAndCache()
        reloadFromCache()
    }

    func refresh() async {
        guard isConfigured else { return }

        isRefreshing = true
        SnapshotCache.setRefreshing(true)
        defer {
            isRefreshing = false
            SnapshotCache.setRefreshing(false)
        }

        _ = await SnapshotSync.fetchAndCache()
        reloadFromCache()
    }
}
