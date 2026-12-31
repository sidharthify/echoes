// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct Composer: View {
    @Binding var draft: Draft
    @Binding var editing: Message?
    @Binding var source: AttachmentSource?
    let focus: FocusState<Bool>.Binding
    // something worth knowing before sending.
    let note: String?
    let isReplying: Bool
    let send: () -> Void
    let stop: () -> Void

    // a new field for every message. one that's emptied while it loses focus keeps its old height.
    @State private var sent = 0
    @ScaledMetric private var scaled: CGFloat = 46

    var body: some View {
        // the buttons and an empty field are the same height. with large text they stop growing
        // before they squeeze the message into a narrow column.
        let height = min(scaled, 60)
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
                if let note {
                    Text(note)
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)

            HStack(alignment: .bottom, spacing: 8) {
                AttachButton(attachments: $draft.attachments, source: $source, size: height)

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
                        .focused(focus)
                        .id(sent)
                        .padding(.horizontal, 4)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(minHeight: height)
                // the tint hides the edge of the glass on a white chat.
                .overlay {
                    RoundedRectangle(cornerRadius: height / 2)
                        .strokeBorder(.separator, lineWidth: 0.5)
                }
                // plain glass lets a dense reply shine through and mix with what's being typed.
                .glassEffect(
                    .regular.tint(Color(.systemBackground).opacity(0.7)).interactive(),
                    in: .rect(cornerRadius: height / 2))

                if isReplying || !draft.isEmpty {
                    Button {
                        if isReplying {
                            stop()
                        } else {
                            send()
                            sent += 1
                        }
                        // leaves the whole screen for reading the reply.
                        focus.wrappedValue = false
                    } label: {
                        Label(
                            isReplying ? "Stop" : "Send",
                            systemImage: isReplying ? "stop.fill" : "arrow.up"
                        )
                        .labelStyle(.iconOnly)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: height, height: height)
                        .contentShape(.circle)
                    }
                    .glassEffect(.regular.tint(.accentColor).interactive(), in: .circle)
                    .keyboardShortcut(.return)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .animation(.snappy(duration: 0.2), value: isReplying || !draft.isEmpty)
            .sensoryFeedback(.impact, trigger: isReplying)
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
        .onChange(of: editing) {
            focus.wrappedValue = editing != nil
        }
    }
}
