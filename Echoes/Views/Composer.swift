// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct Composer: View {
    @Binding var draft: Draft
    @Binding var editing: Message?
    let seesPictures: Bool
    let isReplying: Bool
    let startsFocused: Bool
    let send: () -> Void
    let stop: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Group {
                if editing != nil {
                    HStack {
                        Text("Editing your message")
                        Spacer()
                        Button("Cancel") {
                            editing = nil
                            draft = Draft()
                        }
                    }
                }
                if !seesPictures, draft.attachments.contains(where: { $0.picture != nil }) {
                    Text("This model can't see pictures, so it only gets the text in them.")
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)

            HStack(alignment: .bottom, spacing: 8) {
                AttachButton(attachments: $draft.attachments)

                VStack(alignment: .leading, spacing: 8) {
                    if !draft.attachments.isEmpty {
                        ScrollView(.horizontal) {
                            HStack(spacing: 8) {
                                ForEach(draft.attachments) { attachment in
                                    AttachmentChip(attachment: attachment) {
                                        draft.attachments.removeAll { $0.id == attachment.id }
                                    }
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                    TextField("Message", text: $draft.text, axis: .vertical)
                        .lineLimit(1...8)
                        .focused($isFocused)
                        .padding(.horizontal, 4)
                }
                .padding(.horizontal, 12)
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
                .disabled(!isReplying && draft.isEmpty)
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
