import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: SnapshotStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Snapshot") {
                    LabeledContent("Configured", value: store.isConfigured ? "Yes" : "Sample data")
                    LabeledContent("Cache", value: store.cache.usingSampleData ? "Sample" : "Fetched")
                    Button("Edit snapshot URL and API key") {
                        dismiss()
                        store.showingSetup = true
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
