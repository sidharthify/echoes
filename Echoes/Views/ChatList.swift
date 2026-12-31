// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct ChatList: View {
    @Environment(ChatStore.self) private var store
    @State private var path: [Chat.ID] = []
    @State private var query = ""
    @State private var showsSettings = false

    private var found: [Chat] {
        query.isEmpty ? store.chats : store.chats.filter { $0.contains(query) }
    }

    var body: some View {
        @Bindable var store = store
        NavigationStack(path: $path) {
            List(found) { chat in
                ChatRow(chat: chat)
            }
            .listStyle(.plain)
            .overlay {
                if store.chats.isEmpty {
                    ContentUnavailableView {
                        Text("No chats yet")
                    } description: {
                        Text("Your chats are kept on this iPhone.")
                    } actions: {
                        Button("New chat", action: startNew)
                    }
                } else if found.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Echoes")
            .searchable(text: $query)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") {
                        showsSettings = true
                    }
                }
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
                ToolbarSpacer(.fixed, placement: .bottomBar)
                ToolbarItem(placement: .bottomBar) {
                    Button("New chat", systemImage: "square.and.pencil", action: startNew)
                }
            }
            .navigationDestination(for: Chat.ID.self) { id in
                ChatView(id: id, startNew: startNew)
            }
        }
        .sheet(isPresented: $showsSettings) {
            SettingsView()
        }
        .alert("Couldn't save", isPresented: $store.problem.isPresent) {
        } message: {
            Text(store.problem ?? "")
        }
    }

    // nothing is stored for a new chat until its first message.
    private func startNew() {
        path = [UUID()]
    }
}

private struct ChatRow: View {
    let chat: Chat

    @Environment(ChatStore.self) private var store
    @Environment(Replies.self) private var replies
    @State private var isRenaming = false
    @State private var isDeleting = false
    @State private var name = ""

    var body: some View {
        NavigationLink(value: chat.id) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(chat.name)
                        .font(.headline)
                    Spacer()
                    if replies[chat.id] == nil {
                        Text(chat.updated, format: dateFormat)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ProgressView()
                    }
                }
                Text(chat.messages.last?.text ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
        }
        .swipeActions {
            actions
        }
        .contextMenu {
            actions
        }
        .confirmationDialog("Delete this chat?", isPresented: $isDeleting) {
            Button("Delete chat", role: .destructive) {
                replies.stop(chat.id)
                store.delete(chat.id)
            }
        } message: {
            Text(
                store.backup == nil
                    ? "There's no backup of it." : "It's removed from your backup folder too.")
        }
        .alert("Rename chat", isPresented: $isRenaming) {
            TextField("Name", text: $name)
            Button("Cancel", role: .cancel) {}
            Button("Rename") {
                var renamed = chat
                renamed.title = name.isEmpty ? nil : name
                store.save(renamed)
            }
        }
    }

    @ViewBuilder private var actions: some View {
        Button("Delete", systemImage: "trash") {
            isDeleting = true
        }
        .tint(.red)
        Button("Rename", systemImage: "pencil") {
            name = chat.name
            isRenaming = true
        }
    }

    private var dateFormat: Date.FormatStyle {
        Calendar.current.isDateInToday(chat.updated)
            ? .dateTime.hour().minute() : .dateTime.day().month()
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
