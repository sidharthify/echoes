// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct ServerForm: View {
    @Environment(Connection.self) private var connection
    @Environment(\.dismiss) private var dismiss
    @State private var address = ""
    @State private var problem: String?
    @State private var isConnecting = false
    @FocusState private var isFocused: Bool

    var body: some View {
        Form {
            if connection.server == nil {
                Section {
                    VStack(spacing: 8) {
                        EchoMark()
                        Text("Chat with the models on your own computer.")
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.clear)
            }

            Section {
                TextField("my-pc.example.ts.net", text: $address)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .focused($isFocused)
                    .onSubmit(connect)
            } header: {
                Text("Server address")
            } footer: {
                Text(
                    "The computer that runs llama-server. A Tailscale name works anywhere, an address like 192.168.1.20:8081 only works on the same network."
                )
            }

            if let problem {
                Section {
                    Text(problem)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle(connection.server == nil ? "Echoes" : "Your computer")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                if isConnecting {
                    ProgressView()
                } else {
                    Button("Connect", role: .confirm, action: connect)
                        .disabled(address.isEmpty)
                }
            }
        }
        .onAppear {
            address = connection.server?.url.absoluteString ?? ""
            isFocused = true
        }
    }

    private func connect() {
        guard !address.isEmpty, !isConnecting else {
            return
        }
        isConnecting = true
        problem = nil
        Task {
            do {
                try await connection.connect(to: address)
                dismiss()
            } catch {
                problem = error.localizedDescription
                isFocused = true
            }
            isConnecting = false
        }
    }
}
