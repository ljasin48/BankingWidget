import Foundation

extension Notification.Name {
    static let bankingSnapshotDidUpdate = Notification.Name("bankingSnapshotDidUpdate")
}

enum SnapshotSync {
    /// Reads the latest snapshot from the snapshot app (backed by Postgres)
    /// and writes it into the App Group cache for the home screen and widget.
    /// This never asks Financial Advisor or the Grok bot to write a new snapshot.
    @discardableResult
    static func fetchAndCache() async -> Bool {
        guard KeychainStore.isConfigured else { return false }

        var state = SnapshotCache.load()
        do {
            let snapshot = try await SnapshotClient().fetchSnapshot()
            state.snapshot = snapshot
            if !snapshot.isPartial || snapshot.checking.balance != nil {
                state.lastGoodSnapshot = snapshot
            }
            state.lastFetchError = snapshot.error
            state.lastFetchFailedAt = snapshot.error == nil ? nil : Date()
            state.lastFetchWasOffline = false
            state.usingSampleData = false
            state.previewState = .automatic
            SnapshotCache.save(state)
            notify()
            return true
        } catch SnapshotClientError.offline {
            state.lastFetchWasOffline = true
            state.lastFetchError = SnapshotClientError.offline.errorDescription
            state.lastFetchFailedAt = Date()
            SnapshotCache.save(state)
            notify()
            return false
        } catch {
            state.lastFetchWasOffline = false
            state.lastFetchError = error.localizedDescription
            state.lastFetchFailedAt = Date()
            SnapshotCache.save(state)
            notify()
            return false
        }
    }

    /// Used by the Shortcuts action and `robinhoodbanking://fetch`.
    static func fetchForShortcut() async throws -> String {
        guard KeychainStore.isConfigured else {
            throw SnapshotClientError.notConfigured
        }
        let success = await fetchAndCache()
        let state = SnapshotCache.load()
        if success {
            return "Banking loaded the latest snapshot."
        }
        throw SnapshotShortcutError(state.lastFetchError ?? "The snapshot could not be loaded.")
    }

    private static func notify() {
        NotificationCenter.default.post(name: .bankingSnapshotDidUpdate, object: nil)
    }
}

struct SnapshotShortcutError: LocalizedError {
    var message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
