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

    private let client = SnapshotClient()

    init() {
        SnapshotCache.seedSampleIfNeeded()
        cache = SnapshotCache.load()
        isConfigured = KeychainStore.isConfigured
        showingSetup = !isConfigured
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

    func applyLaunchPreviewIfNeeded() {
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("-sampleHome") else { return }
        useSampleSnapshot()
        if let index = arguments.firstIndex(of: "-previewState"),
           arguments.indices.contains(index + 1),
           let preview = SnapshotPreviewState(rawValue: arguments[index + 1]) {
            setPreviewState(preview)
        }
    }

    func saveSetup(url: String, apiKey: String) async {
        setupError = nil
        let trimmedURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty, !trimmedKey.isEmpty else {
            setupError = "Enter both the snapshot URL and the read API key."
            return
        }
        do {
            try KeychainStore.save(account: KeychainStore.snapshotURLAccount, value: trimmedURL)
            try KeychainStore.save(account: KeychainStore.apiKeyAccount, value: trimmedKey)
            isConfigured = true
            showingSetup = false
            await fetchLatest()
        } catch {
            setupError = "Could not save the URL and key in Keychain."
        }
    }

    func useSampleSnapshot() {
        var state = cache
        let sample = SampleSnapshot.make()
        state.snapshot = sample
        state.lastGoodSnapshot = sample
        state.lastFetchError = nil
        state.lastFetchFailedAt = nil
        state.lastFetchWasOffline = false
        state.usingSampleData = true
        state.previewState = .automatic
        persist(state)
        showingSetup = false
    }

    func setPreviewState(_ preview: SnapshotPreviewState) {
        var state = cache
        state.previewState = preview
        if preview != .automatic {
            state.usingSampleData = true
        }
        persist(state)
    }

    func fetchLatest() async {
        if cache.usingSampleData && !isConfigured {
            var state = cache
            state.snapshot = SampleSnapshot.make()
            state.lastGoodSnapshot = state.snapshot
            state.lastFetchError = nil
            state.lastFetchWasOffline = false
            persist(state)
            return
        }

        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let snapshot = try await client.fetchSnapshot()
            var state = cache
            state.snapshot = snapshot
            if !snapshot.isPartial || snapshot.checking.balance != nil {
                state.lastGoodSnapshot = snapshot
            }
            state.lastFetchError = snapshot.error
            state.lastFetchFailedAt = snapshot.error == nil ? nil : Date()
            state.lastFetchWasOffline = false
            state.usingSampleData = false
            state.previewState = .automatic
            persist(state)
        } catch SnapshotClientError.offline {
            var state = cache
            state.lastFetchWasOffline = true
            state.lastFetchError = SnapshotClientError.offline.errorDescription
            state.lastFetchFailedAt = Date()
            persist(state)
        } catch {
            var state = cache
            state.lastFetchWasOffline = false
            state.lastFetchError = error.localizedDescription
            state.lastFetchFailedAt = Date()
            persist(state)
        }
    }

    func refresh() async {
        isRefreshing = true
        defer { isRefreshing = false }

        if !isConfigured || cache.usingSampleData {
            try? await Task.sleep(for: .milliseconds(600))
            var state = cache
            let sample = SampleSnapshot.make()
            state.snapshot = sample
            state.lastGoodSnapshot = sample
            state.lastFetchError = nil
            state.lastFetchWasOffline = false
            state.usingSampleData = true
            persist(state)
            return
        }

        let previousUpdatedAt = cache.displaySnapshot?.updatedAt
        await client.requestRefresh()

        for _ in 0..<8 {
            do {
                let snapshot = try await client.fetchSnapshot()
                if previousUpdatedAt == nil || snapshot.updatedAt > previousUpdatedAt! {
                    var state = cache
                    state.snapshot = snapshot
                    state.lastGoodSnapshot = snapshot
                    state.lastFetchError = snapshot.isPartial ? (snapshot.error ?? "A source was missing.") : nil
                    state.lastFetchFailedAt = snapshot.isPartial ? Date() : nil
                    state.lastFetchWasOffline = false
                    state.usingSampleData = false
                    persist(state)
                    return
                }
            } catch SnapshotClientError.offline {
                var state = cache
                state.lastFetchWasOffline = true
                state.lastFetchError = SnapshotClientError.offline.errorDescription
                persist(state)
                return
            } catch {
                var state = cache
                state.lastFetchWasOffline = false
                state.lastFetchError = error.localizedDescription
                state.lastFetchFailedAt = Date()
                persist(state)
                return
            }
            try? await Task.sleep(for: .seconds(2))
        }

        var state = cache
        state.lastFetchError = SnapshotClientError.timeout.errorDescription
        state.lastFetchFailedAt = Date()
        persist(state)
    }

    private func persist(_ state: CachedBankingState) {
        cache = state
        SnapshotCache.save(state)
    }
}
