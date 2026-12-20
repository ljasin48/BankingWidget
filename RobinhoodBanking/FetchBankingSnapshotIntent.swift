import AppIntents
import Foundation

struct FetchBankingSnapshotIntent: AppIntent {
    static var title: LocalizedStringResource = "Fetch Banking Snapshot"
    static var description = IntentDescription("Loads the latest snapshot from the snapshot app and updates the Banking widget. This does not ask the Grok bot to write a new snapshot.")
    static var openAppWhenRun = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message = try await SnapshotSync.fetchForShortcut()
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

struct BankingShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: FetchBankingSnapshotIntent(),
            phrases: [
                "Fetch \(.applicationName) snapshot",
                "Update the \(.applicationName) widget",
            ],
            shortTitle: "Fetch Snapshot",
            systemImageName: "arrow.clockwise"
        )
    }
}
