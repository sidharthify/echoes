// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct MainView: View {
    @Environment(ChatStore.self) private var store
    // nothing is stored for a new chat until its first message.
    @State private var chat = UUID()
    @State private var opensKeyboard = false
    @State private var showsChats = false

    var body: some View {
        @Bindable var store = store
        Drawer(isOpen: $showsChats) {
            ChatSidebar(selection: chat, open: open, startNew: startNew)
        } content: {
            NavigationStack {
                ChatView(id: chat, opensKeyboard: opensKeyboard)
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
        .alert("Couldn't save", isPresented: $store.problem.isPresent) {
        } message: {
            Text(store.problem ?? "")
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
