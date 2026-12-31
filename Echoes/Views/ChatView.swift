// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct ChatView: View {
    let id: Chat.ID
    let startNew: () -> Void

    @Environment(ChatStore.self) private var store
    @Environment(Replies.self) private var replies
    @Environment(Connection.self) private var connection
    @State private var draft = ""
    @State private var editing: Message?
    @State private var position = ScrollPosition(edge: .bottom)
    @State private var isAtBottom = true

    var body: some View {
        let reply = replies[id]
        // the reply that's coming in keeps its id once it's saved, so nothing jumps when it's done.
        let messages = (store[id]?.messages ?? []) + (reply.map { [$0.message] } ?? [])

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForEach(messages) { message in
                    let isLive = message.id == reply?.message.id
                    if message.role == .user {
                        UserMessage(message: message, edit: edit)
                    } else {
                        ReplyView(
                            message: message,
                            phase: isLive ? reply?.phase : nil,
                            retry: message == messages.last
                                ? { replies.retry(message, in: id) } : nil
                        )
                    }
                }
                if reply == nil, let last = messages.last, last.role == .user {
                    Button("Ask again") {
                        replies.retry(last, in: id)
                    }
                }
            }
            .padding()
        }
        .overlay {
            if messages.isEmpty {
                ContentUnavailableView {
                    Text("New chat")
                } description: {
                    Text("Messages go straight to your own computer.")
                }
            }
        }
        .defaultScrollAnchor(.bottom, for: .initialOffset)
        .defaultScrollAnchor(.bottom, for: .sizeChanges)
        .scrollPosition($position)
        .scrollDismissesKeyboard(.interactively)
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.visibleRect.maxY >= geometry.contentSize.height - 40
        } action: { _, isAtBottom in
            self.isAtBottom = isAtBottom
        }
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: 8) {
                if !isAtBottom {
                    Button("Scroll to the end", systemImage: "chevron.down") {
                        withAnimation {
                            position.scrollTo(edge: .bottom)
                        }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                }
                Composer(
                    draft: $draft,
                    editing: $editing,
                    isReplying: reply != nil,
                    startsFocused: messages.isEmpty,
                    send: send,
                    stop: { replies.stop(id) }
                )
            }
        }
        .navigationTitle(connection.model)
        .navigationSubtitle(connection.status)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarTitleMenu {
            ModelMenu()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New chat", systemImage: "square.and.pencil", action: startNew)
                    .disabled(messages.isEmpty)
            }
        }
    }

    private func edit(_ message: Message) {
        editing = message
        draft = message.text
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return
        }
        replies.send(text, in: id, replacing: editing?.id)
        draft = ""
        editing = nil
        position.scrollTo(edge: .bottom)
    }
}
