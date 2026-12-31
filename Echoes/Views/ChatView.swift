// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

// how much of the chat fits on the screen, and whether that's the end of it.
private struct Viewport: Equatable {
    let room: CGFloat
    let isAtEnd: Bool
}

struct ChatView: View {
    let id: Chat.ID
    let opensKeyboard: Bool
    @Binding var draft: Draft

    @Environment(ChatStore.self) private var store
    @Environment(Replies.self) private var replies
    @Environment(Connection.self) private var connection
    @State private var editing: Message?
    @State private var source: AttachmentSource?
    @FocusState private var isWriting: Bool
    @State private var position = ScrollPosition(idType: Message.ID?.self)
    @State private var room: CGFloat = 0
    @State private var isAtEnd = true
    // the question that stays at the top until the user scrolls.
    @State private var held: Message.ID?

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
                    .transition(.offset(y: 24).combined(with: .opacity))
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
        .simultaneousGesture(
            TapGesture().onEnded {
                isWriting = false
            }
        )
        .overlay {
            if messages.isEmpty, draft.isEmpty {
                Greeting()
            }
        }
        .defaultScrollAnchor(.bottom, for: .initialOffset)
        .scrollPosition($position)
        .scrollDismissesKeyboard(.interactively)
        .onScrollGeometryChange(for: Viewport.self) { geometry in
            Viewport(
                room: geometry.containerSize.height - geometry.contentInsets.top
                    - geometry.contentInsets.bottom - Self.spacing,
                isAtEnd: geometry.visibleRect.maxY >= geometry.contentSize.height - 40)
        } action: { old, new in
            room = max(0, new.room)
            isAtEnd = new.isAtEnd
            guard old.room != new.room else {
                return
            }
            // the keyboard would cover the end of the chat otherwise.
            if held == nil, old.isAtEnd {
                position.scrollTo(edge: .bottom)
            }
        }
        // the keyboard closes while a question is on its way up. it can only get all the way there
        // once the room below it has grown too, which it has by the time this runs.
        .onChange(of: room) {
            if let held {
                position.scrollTo(id: held, anchor: .top)
            }
        }
        .onScrollPhaseChange { _, phase in
            if phase == .interacting {
                held = nil
            }
        }
        // the reply isn't followed while it's written, so it can be read from the start.
        .onChange(of: exchanges.last?.id) { _, newest in
            hold(newest)
        }
        // floats over the chat instead of sitting in the bar. there it would resize the chat, which
        // decides whether this button shows, and the two would keep setting each other off.
        .overlay(alignment: .bottom) {
            if !isAtEnd {
                Button("Scroll to the end", systemImage: "chevron.down") {
                    held = nil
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
        // the hard one puts a band with a line on it behind the message field.
        .scrollEdgeEffectStyle(.soft, for: .all)
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: 12) {
                if messages.isEmpty, draft.isEmpty, connection.problem == nil {
                    Starts {
                        source = $0
                    } write: {
                        isWriting = true
                    }
                    .transition(.opacity)
                }
                Composer(
                    draft: $draft,
                    editing: $editing,
                    source: $source,
                    focus: $isWriting,
                    note: note(on: messages),
                    isReplying: reply != nil,
                    send: send,
                    stop: { replies.stop(id) }
                )
            }
            .padding(.top, 8)
            .animation(.easeOut(duration: 0.2), value: draft.isEmpty)
        }
        .onAppear {
            isWriting = opensKeyboard
        }
        .navigationTitle(connection.model)
        .navigationSubtitle(connection.status)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarTitleMenu {
            ModelMenu()
        }
    }

    @ViewBuilder private func row(for message: Message, reply: Reply?) -> some View {
        let versions = reply == nil ? store[id]?.versions(of: message.id) ?? [] : []
        let picker =
            versions.count > 1
            ? VersionPicker(versions: versions, current: message.id, show: show) : nil
        if message.role == .user {
            VStack(alignment: .trailing, spacing: 0) {
                UserMessage(message: message, edit: edit)
                picker
                    .padding(.trailing, -12)
            }
        } else {
            ReplyView(
                saved: message,
                live: message.id == reply?.placeholder.id ? reply : nil,
                versions: picker,
                retry: reply == nil ? { model in retry(message, with: model) } : nil
            )
        }
    }

    private func retry(_ message: Message, with model: Model.ID?) {
        replies.retry(message, in: id, with: model)
        hold(store[id]?.messages.exchanges.last?.id)
    }

    private func hold(_ question: Message.ID?) {
        held = question
        withAnimation(.snappy(duration: 0.3)) {
            position.scrollTo(id: question, anchor: .top)
        }
    }

    private func note(on messages: [Message]) -> String? {
        if draft.attachments.contains(where: { $0.picture != nil }),
            connection.current?.seesPictures != true
        {
            return "This model can't see pictures, so it only gets the text in them."
        }
        if let used = messages.last(where: { $0.tokens != nil })?.tokens,
            let context = connection.current?.meta?.context, used > context * 4 / 5
        {
            return "This chat is almost too long for the model. A new one gives it room again."
        }
        return nil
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
        withAnimation(.snappy(duration: 0.3)) {
            replies.send(draft, in: id, replacing: editing?.id)
        }
        draft = Draft()
        editing = nil
    }
}
