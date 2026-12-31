// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

// asks for the address of something on the user's computer and only goes on once it answers.
struct AddressForm<Extras: View>: View {
    let title: String
    let placeholder: String
    let explanation: String
    @State var address: String
    let connect: (String) async throws -> Void
    @ViewBuilder let extras: Extras

    @Environment(\.dismiss) private var dismiss
    @State private var problem: String?
    @State private var isConnecting = false
    @FocusState private var isFocused: Bool

    var body: some View {
        Form {
            extras

            Section {
                TextField(placeholder, text: $address)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .focused($isFocused)
                    .onSubmit(tryConnecting)
            } header: {
                Text("Address")
            } footer: {
                Text(explanation)
            }

            if let problem {
                Section {
                    Text(problem)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                if isConnecting {
                    ProgressView()
                } else {
                    Button("Connect", role: .confirm, action: tryConnecting)
                        .disabled(address.isEmpty)
                }
            }
        }
        .onAppear {
            isFocused = true
        }
    }

    private func tryConnecting() {
        guard !address.isEmpty, !isConnecting else {
            return
        }
        isConnecting = true
        problem = nil
        Task {
            do {
                try await connect(address)
                dismiss()
            } catch {
                problem = error.localizedDescription
                isFocused = true
            }
            isConnecting = false
        }
    }
}
