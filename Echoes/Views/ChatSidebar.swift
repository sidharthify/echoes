// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct ChatSidebar: View {
    let selection: Chat.ID
    let open: (Chat.ID) -> Void
    let startNew: () -> Void

    @Environment(ChatStore.self) private var store
    @State private var query = ""
    @State private var showsSettings = false

    private var found: [Chat] {
        query.isEmpty ? store.chats : store.chats.filter { $0.contains(query) }
    }

    var body: some View {
        NavigationStack {
            List(found.byPeriod()) { period in
                Section(period.title) {
                    ForEach(period.chats) { chat in
                        ChatRow(chat: chat, isOpen: chat.id == selection) {
                            open(chat.id)
                        } deleted: {
                            if chat.id == selection {
                                open(UUID())
                            }
                        }
                    }
                }
                .listSectionSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color(.secondarySystemBackground))
            .overlay {
                if store.chats.isEmpty {
                    Text("Your chats show up here.")
                        .foregroundStyle(.secondary)
                } else if found.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Chats")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
            .toolbar {
                ToolbarItem(placement: .bottomBar) {
                    Button("Settings", systemImage: "gearshape") {
                        showsSettings = true
                    }
                }
                ToolbarSpacer(.flexible, placement: .bottomBar)
                ToolbarItem(placement: .bottomBar) {
                    Button("New chat", systemImage: "square.and.pencil", action: startNew)
                        .labelStyle(.titleAndIcon)
                        .buttonStyle(.glassProminent)
                }
            }
        }
        .sheet(isPresented: $showsSettings) {
            SettingsView()
        }
    }
}

private struct ChatRow: View {
    let chat: Chat
    let isOpen: Bool
    let open: () -> Void
    let deleted: () -> Void

    @Environment(ChatStore.self) private var store
    @Environment(Replies.self) private var replies
    @State private var isRenaming = false
    @State private var isDeleting = false
    @State private var name = ""

    var body: some View {
        Button(action: open) {
            HStack {
                Text(chat.name)
                    .lineLimit(1)
                Spacer()
                if replies[chat.id] != nil {
                    ProgressView()
                }
            }
        }
        .listRowSeparator(.hidden)
        .listRowBackground(
            RoundedRectangle(cornerRadius: 12)
                .fill(isOpen ? AnyShapeStyle(.fill.secondary) : AnyShapeStyle(.clear))
                .padding(.horizontal, 8)
        )
        .contextMenu {
            Button("Rename", systemImage: "pencil") {
                name = chat.name
                isRenaming = true
            }
            Button(
                chat.isPinned == true ? "Unpin" : "Pin",
                systemImage: chat.isPinned == true ? "pin.slash" : "pin"
            ) {
                var changed = chat
                changed.isPinned = chat.isPinned == true ? nil : true
                store.save(changed)
            }
            ShareLink(item: chat.markdown, preview: SharePreview(chat.name))
            Button("Delete", systemImage: "trash", role: .destructive) {
                isDeleting = true
            }
        }
        .confirmationDialog("Delete this chat?", isPresented: $isDeleting) {
            Button("Delete chat", role: .destructive) {
                replies.stop(chat.id)
                store.delete(chat.id)
                deleted()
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
}
