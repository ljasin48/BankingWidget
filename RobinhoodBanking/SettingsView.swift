import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: SnapshotStore
    @Environment(\.dismiss) private var dismiss
    @State private var url = KeychainStore.snapshotURL ?? ""
    @State private var grokBuildAPIKey = ""
    @State private var bankingRead = ""
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            List {
                Section("Snapshot") {
                    LabeledContent("Configured", value: store.isConfigured ? "Yes" : "Sample data")
                    LabeledContent("Cache", value: store.cache.usingSampleData ? "Sample" : "Fetched")
                    TextField("Snapshot app URL", text: $url)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    SecureField(
                        KeychainStore.grokBuildAPIKey == nil ? "Grok Build API key" : "Grok Build API key saved",
                        text: $grokBuildAPIKey
                    )
                    SecureField(
                        KeychainStore.bankingRead == nil ? "BANKING_READ" : "BANKING_READ saved",
                        text: $bankingRead
                    )
                    Button(isSaving ? "Saving…" : "Save connection") {
                        Task {
                            isSaving = true
                            await store.saveSetup(url: url, grokBuildAPIKey: grokBuildAPIKey, bankingRead: bankingRead)
                            grokBuildAPIKey = ""
                            bankingRead = ""
                            isSaving = false
                            if store.setupError == nil {
                                dismiss()
                            }
                        }
                    }
                    .disabled(isSaving)
                    if let setupError = store.setupError {
                        Text(setupError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                    Button("Reload sample snapshot") {
                        store.useSampleSnapshot()
                    }
                }

                Section("Preview states") {
                    Picker("Widget and app state", selection: previewBinding) {
                        ForEach(SnapshotPreviewState.allCases) { state in
                            Text(state.title).tag(state)
                        }
                    }
                    Text("Automatic uses the cached snapshot, network, and last fetch result. The other choices are for first-build review.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var previewBinding: Binding<SnapshotPreviewState> {
        Binding(
            get: { store.cache.previewState },
            set: { store.setPreviewState($0) }
        )
    }
}
