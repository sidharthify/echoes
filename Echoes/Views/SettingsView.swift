// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct SettingsView: View {
    @Environment(Connection.self) private var connection
    @Environment(\.dismiss) private var dismiss
    @AppStorage("instructions") private var instructions = ""
    @AppStorage("serif") private var serif = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        ServerForm()
                    } label: {
                        LabeledContent("Server", value: connection.computer)
                    }
                } footer: {
                    if let problem = connection.problem {
                        Text(problem)
                    } else {
                        Text("Connected, with ^[\(connection.models.count) model](inflect: true).")
                    }
                }

                Section {
                    NavigationLink {
                        SearchForm()
                    } label: {
                        LabeledContent(
                            "Web search", value: connection.search?.url.host() ?? "Not set up")
                    }
                }

                Section {
                    TextField(
                        "Answer briefly and use metric units", text: $instructions, axis: .vertical
                    )
                    .lineLimit(3...10)
                } header: {
                    Text("Instructions")
                } footer: {
                    Text("Sent to the model at the start of every chat.")
                }

                Section {
                    Picker("Font for replies", selection: $serif) {
                        Text("San Francisco").tag(false)
                        Text("New York").tag(true)
                    }
                }

                BackupSection()

                Section {
                    Link(
                        "Source code",
                        destination: URL(string: "https://github.com/sidharthify/echoes")!)
                    LabeledContent("Version", value: Bundle.main.version)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct BackupSection: View {
    @Environment(ChatStore.self) private var store
    @State private var isPicking = false
    @State private var isWorking = false
    @State private var result: String?

    var body: some View {
        Section {
            if let folder = store.backup?.folder {
                LabeledContent("Folder", value: folder.lastPathComponent)
            }
            Button(store.backup == nil ? "Choose a folder" : "Change folder") {
                isPicking = true
            }
            .disabled(isWorking)
            if store.backup != nil {
                Button("Stop backing up", role: .destructive) {
                    store.stopBackingUp()
                    result = nil
                }
            }
        } header: {
            Text("Backup")
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                if let message = store.backupProblem ?? result {
                    Text(message)
                        .foregroundStyle(.primary)
                }
                Text(
                    "Every chat is also saved to this folder. Pick one in iCloud Drive and your chats survive losing the phone. To get them back, choose the same folder again."
                )
            }
        }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.folder]) { picked in
            isWorking = true
            Task {
                do {
                    let restored = try await store.backUp(to: try picked.get())
                    result =
                        "Your chats are backed up."
                        + (restored > 0 ? " Restored: \(restored)." : "")
                } catch {
                    result = error.localizedDescription
                }
                isWorking = false
            }
        }
    }
}

extension Bundle {
    fileprivate var version: String {
        object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}
