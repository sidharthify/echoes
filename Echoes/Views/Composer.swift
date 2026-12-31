// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct Composer: View {
    @Binding var draft: String
    @Binding var editing: Message?
    let isReplying: Bool
    let startsFocused: Bool
    let send: () -> Void
    let stop: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if editing != nil {
                HStack {
                    Text("Sending this replaces everything after it.")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Cancel") {
                        editing = nil
                        draft = ""
                    }
                }
                .font(.footnote)
                .padding(.horizontal, 16)
            }

            HStack(alignment: .bottom, spacing: 8) {
                TextField("Message", text: $draft, axis: .vertical)
                    .lineLimit(1...8)
                    .focused($isFocused)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 24))

                Button(
                    isReplying ? "Stop" : "Send",
                    systemImage: isReplying ? "stop.fill" : "arrow.up"
                ) {
                    if isReplying {
                        stop()
                    } else {
                        send()
                    }
                    // leaves the whole screen for reading the reply.
                    isFocused = false
                }
                .labelStyle(.iconOnly)
                .fontWeight(.semibold)
                .contentTransition(.symbolEffect(.replace))
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .keyboardShortcut(.return)
                .disabled(!isReplying && draft.allSatisfy(\.isWhitespace))
                .sensoryFeedback(.impact, trigger: isReplying)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
        .onAppear {
            isFocused = startsFocused
        }
        .onChange(of: editing) {
            isFocused = editing != nil
        }
    }
}
