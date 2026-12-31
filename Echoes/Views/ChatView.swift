// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct ChatView: View {
    let id: Chat.ID
    let opensKeyboard: Bool
    @Binding var draft: Draft

    @Environment(ChatStore.self) private var store
    @Environment(Replies.self) private var replies
    @Environment(Connection.self) private var connection
    @State private var editing: Message?
    @State private var position = ScrollPosition(idType: Message.ID?.self)
    @State private var room: CGFloat = 0
    @State private var isAtEnd = true

    private static let spacing: CGFloat = 24

    var body: some View {
        let reply = replies[id]
        // the reply that's coming in keeps its id once it's saved, so nothing jumps when it's done.
        let messages = (store[id]?.messages ?? []) + (reply.map { [$0.placeholder] } ?? [])
        let exchanges = messages.exchanges

        ScrollView {
            LazyVStack(alignment: .leading, spacing: Self.spacing) {
                ForEach(exchanges) { exchange in
                    VStack(alignment: .leading, spacing: Self.spacing) {
                        ForEach(exchange.messages) { message in
                            row(for: message, reply: reply)
                        }
                        if reply == nil, exchange.messages.last?.role == .user,
                            exchange.id == exchanges.last?.id
                        {
                            Button("Ask again") {
                                replies.retry(exchange.messages[0], in: id)
                            }
                        }
                    }
                    // the last question can go to the top because this leaves room for the reply.
                    .frame(
                        maxWidth: .infinity,
                        minHeight: exchange.id == exchanges.last?.id ? room : nil,
                        alignment: .topLeading)
                }
            }
            .scrollTargetLayout()
            .padding(.horizontal)
            .padding(.vertical, Self.spacing / 2)
        }
        .overlay {
            if messages.isEmpty {
                Greeting()
            }
        }
        .defaultScrollAnchor(.bottom, for: .initialOffset)
        .scrollPosition($position)
        .scrollDismissesKeyboard(.interactively)
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            geometry.containerSize.height - geometry.contentInsets.top
                - geometry.contentInsets.bottom - Self.spacing
        } action: { _, room in
            self.room = max(0, room)
        }
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.visibleRect.maxY >= geometry.contentSize.height - 40
        } action: { _, isAtEnd in
            self.isAtEnd = isAtEnd
        }
        // the reply isn't followed while it's written, so it can be read from the start.
        .onChange(of: exchanges.last?.id) { _, newest in
            withAnimation(.snappy) {
                position.scrollTo(id: newest, anchor: .top)
            }
        }
        // floats over the chat instead of sitting in the bar. there it would resize the chat, which
        // decides whether this button shows, and the two would keep setting each other off.
        .overlay(alignment: .bottom) {
            if !isAtEnd {
                Button("Scroll to the end", systemImage: "chevron.down") {
                    withAnimation(.snappy) {
                        position.scrollTo(edge: .bottom)
                    }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .padding(.bottom, 8)
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: isAtEnd)
        // the soft one lets a dense reply show through the message field.
        .scrollEdgeEffectStyle(.hard, for: .bottom)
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

    @ViewBuilder private func row(for message: Message, reply: Reply?) -> some View {
        if message.role == .user {
            UserMessage(message: message, edit: edit)
        } else {
            ReplyView(
                saved: message,
                live: message.id == reply?.placeholder.id ? reply : nil,
                retry: reply == nil ? { replies.retry(message, in: id, with: $0) } : nil
            )
        }
        if reply == nil, let versions = store[id]?.versions(of: message.id), versions.count > 1 {
            VersionPicker(versions: versions, current: message.id, show: show)
                .frame(
                    maxWidth: .infinity,
                    alignment: message.role == .user ? .trailing : .leading)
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
    }
}
