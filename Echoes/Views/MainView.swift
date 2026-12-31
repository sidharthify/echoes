// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct MainView: View {
    @Environment(ChatStore.self) private var store
    // nothing is stored for a new chat until its first message.
    @State private var chat = UUID()
    @State private var opensKeyboard = false
    @State private var showsChats = false
    @State private var drafts: [Chat.ID: Draft] = [:]
    @AppStorage("lastChat") private var lastChat = ""

    var body: some View {
        @Bindable var store = store
        Drawer(isOpen: $showsChats) {
            ChatSidebar(selection: chat, open: open, startNew: startNew)
        } content: {
            NavigationStack {
                ChatView(
                    id: chat, opensKeyboard: opensKeyboard, draft: $drafts[of: chat]
                )
                .id(chat)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Chats", systemImage: "line.3.horizontal") {
                            showsChats = true
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("New chat", systemImage: "square.and.pencil", action: startNew)
                            .disabled(store[chat] == nil)
                    }
                }
            }
        }
        .onAppear(perform: goBack)
        .onChange(of: chat) {
            lastChat = chat.uuidString
        }
        .alert("Couldn't save", isPresented: $store.problem.isPresent) {
        } message: {
            Text(store.problem ?? "")
        }
    }

    // a chat from the last hour is probably not over yet.
    private func goBack() {
        if let last = UUID(uuidString: lastChat), let updated = store[last]?.updated,
            updated > .now - 3600
        {
            chat = last
        }
    }

    private func open(_ id: Chat.ID) {
        opensKeyboard = false
        chat = id
        showsChats = false
    }

    private func startNew() {
        opensKeyboard = true
        chat = UUID()
        showsChats = false
    }
}

extension [Chat.ID: Draft] {
    fileprivate subscript(of chat: Chat.ID) -> Draft {
        get { self[chat] ?? Draft() }
        set { self[chat] = newValue.isEmpty ? nil : newValue }
    }
}

extension Binding<String?> {
    fileprivate var isPresent: Binding<Bool> {
        Binding<Bool> {
            wrappedValue != nil
        } set: { isPresent in
            if !isPresent {
                wrappedValue = nil
            }
        }
    }
}
