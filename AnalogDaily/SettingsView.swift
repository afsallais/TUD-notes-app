import SwiftUI

struct SettingsView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appearance") private var appearance = 0
    @AppStorage("reminder") private var reminder = false
    @State private var idea = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Ideas") {
                    HStack {
                        TextField("New idea", text: $idea)
                            .submitLabel(.done)
                            .onSubmit(add)
                        Button("Add", action: add)
                            .disabled(idea.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    ForEach(store.state.ideas, id: \.self) { Text($0) }
                        .onDelete { store.deleteIdeas(at: $0) }
                }

                Section("Appearance") {
                    Picker("Theme", selection: $appearance) {
                        Text("System").tag(0)
                        Text("Light").tag(1)
                        Text("Dark").tag(2)
                    }
                }

                Section {
                    Toggle("Daily reminder at 07:00", isOn: $reminder)
                        .onChange(of: reminder) { _, on in
                            Task {
                                let ok = await store.setReminder(enabled: on)
                                if !ok { reminder = false }
                            }
                        }
                }

                Section {
                    Button {
                        Task { await store.refresh() }
                    } label: {
                        HStack {
                            Text("Sync now")
                            Spacer()
                            if store.syncing { ProgressView() }
                        }
                    }
                } footer: {
                    if store.syncFailed {
                        Text("Couldn't reach the data feed. Check your connection and try again. Showing the data that shipped with the app.")
                    } else if let last = store.lastSync {
                        Text("Last synced \(last.formatted(date: .abbreviated, time: .shortened)).")
                    } else {
                        Text("Showing the data that shipped with the app.")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func add() {
        store.addIdea(idea)
        idea = ""
    }
}
