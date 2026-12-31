// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct ChatView: View {
    let id: Chat.ID
    let opensKeyboard: Bool

    @Environment(ChatStore.self) private var store
    @Environment(Replies.self) private var replies
    @Environment(Connection.self) private var connection
    @State private var draft = Draft()
    @State private var editing: Message?
    @State private var position = ScrollPosition(edge: .bottom)
    @State private var isAtBottom = true

    var body: some View {
        let chat = store[id]
        let reply = replies[id]
        // the reply that's coming in keeps its id once it's saved, so nothing jumps when it's done.
        let messages = (chat?.messages ?? []) + (reply.map { [$0.message] } ?? [])

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForEach(messages) { message in
                    if message.role == .user {
                        UserMessage(message: message, edit: edit)
                    } else {
                        ReplyView(
                            message: message,
                            phase: message.id == reply?.message.id ? reply?.phase : nil,
                            retry: reply == nil ? { replies.retry(message, in: id) } : nil
                        )
                    }
                    if reply == nil, let versions = chat?.versions(of: message.id),
                        versions.count > 1
                    {
                        VersionPicker(versions: versions, current: message.id, show: show)
                            .frame(
                                maxWidth: .infinity,
                                alignment: message.role == .user ? .trailing : .leading)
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
                Greeting()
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
        // floats over the chat instead of sitting in the bar. there it would resize the chat, which
        // decides whether this button shows, and the two would keep setting each other off.
        .overlay(alignment: .bottom) {
            if !isAtBottom {
                Button("Scroll to the end", systemImage: "chevron.down") {
                    withAnimation {
                        position.scrollTo(edge: .bottom)
                    }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .padding(.bottom, 8)
            }
        }
        .safeAreaBar(edge: .bottom) {
            Composer(
                draft: $draft,
                editing: $editing,
                seesPictures: connection.current?.seesPictures ?? false,
                isReplying: reply != nil,
                startsFocused: opensKeyboard,
                send: send,
                stop: { replies.stop(id) }
            )
        }
        .navigationTitle(connection.model)
        .navigationSubtitle(connection.status)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarTitleMenu {
            ModelMenu()
        }
    }

    private func edit(_ message: Message) {
        editing = message
        draft = Draft(text: message.text, attachments: message.attachments ?? [])
    }

    private func show(version: Message.ID) {
        guard var chat = store[id] else {
            return
        }
        chat.show(version: version)
        store.save(chat)
    }

    private func send() {
        guard !draft.isEmpty else {
            return
        }
        replies.send(draft, in: id, replacing: editing?.id)
        draft = Draft()
        editing = nil
        position.scrollTo(edge: .bottom)
    }
}
