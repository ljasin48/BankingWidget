import SwiftUI

struct SetupView: View {
    @EnvironmentObject private var store: SnapshotStore
    @State private var url = KeychainStore.snapshotURL ?? ""
    @State private var grokBuildAPIKey = ""
    @State private var bankingRead = ""
    @State private var isSaving = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(BankingTheme.greenDeep)
                    .frame(width: 64, height: 64)
                    .overlay {
                        Text("B")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(.white)
                    }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Set up Banking")
                        .font(.system(size: 34, weight: .bold))
                    Text("Connect this iPhone to your private snapshot app. The widget never signs in to Robinhood.")
                        .foregroundStyle(BankingTheme.secondary)
                }

                field(
                    title: "Snapshot app URL",
                    prompt: "https://your-private-app.example",
                    text: $url,
                    footnote: "Stored in Keychain. Used only to fetch the snapshot.",
                    isSecure: false
                )

                field(
                    title: "Grok Build API key",
                    prompt: KeychainStore.grokBuildAPIKey == nil ? "Paste the Grok Build API key" : "Saved. Paste a replacement to change it",
                    text: $grokBuildAPIKey,
                    footnote: "Sent in x-cursor-app-token so the request can pass the Grok Build gate.",
                    isSecure: true
                )

                field(
                    title: "BANKING_READ",
                    prompt: KeychainStore.bankingRead == nil ? "Paste BANKING_READ" : "Saved. Paste a replacement to change it",
                    text: $bankingRead,
                    footnote: "Sent in x-banking-read-token. The write secret stays with Financial Advisor.",
                    isSecure: true
                )

                Text("The snapshot holds bank, investment, retirement, loan, and card balances. It never includes account numbers, routing numbers, or full card numbers.")
                    .font(.footnote)
                    .foregroundStyle(BankingTheme.secondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(BankingTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                if let setupError = store.setupError {
                    Text(setupError)
                        .font(.footnote)
                        .foregroundStyle(BankingTheme.danger)
                }

                Button {
                    Task {
                        isSaving = true
                        await store.saveSetup(url: url, grokBuildAPIKey: grokBuildAPIKey, bankingRead: bankingRead)
                        isSaving = false
                    }
                } label: {
                    Text(isSaving ? "Saving…" : "Save and fetch snapshot")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(BankingTheme.green, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.black)
                }
                .disabled(isSaving)

                Button("Use sample snapshot for now") {
                    store.useSampleSnapshot()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(BankingTheme.green)
                .frame(maxWidth: .infinity)

                Text("Read-only. No transfers, payments, or trades.")
                    .font(.footnote)
                    .foregroundStyle(BankingTheme.tertiary)
                    .frame(maxWidth: .infinity)
            }
            .padding(24)
        }
        .background(BankingTheme.background)
        .foregroundStyle(BankingTheme.text)
    }

    private func field(
        title: String,
        prompt: String,
        text: Binding<String>,
        footnote: String,
        isSecure: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(BankingTheme.secondary)
            Group {
                if isSecure {
                    SecureField(prompt, text: text)
                        .textContentType(.oneTimeCode)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } else {
                    TextField(prompt, text: text)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                }
            }
            .padding(14)
            .background(BankingTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            Text(footnote)
                .font(.caption)
                .foregroundStyle(BankingTheme.tertiary)
        }
    }
}
