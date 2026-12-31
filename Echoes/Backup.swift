// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// a second copy of every chat in a folder the user picked.
// it's an actor because iCloud Drive can take its time, and that can't hold up the app.
actor Backup {
    nonisolated let folder: URL

    init(folder: URL) {
        self.folder = folder
    }

    func read() throws -> [Chat] {
        try access { try $0.read() }
    }

    func write(_ chats: [Chat]) throws {
        try access { try chats.forEach($0.write) }
    }

    func delete(_ id: Chat.ID) throws {
        try access { try $0.delete(id) }
    }

    private func access<Value>(_ work: (ChatFolder) throws -> Value) throws -> Value {
        guard folder.startAccessingSecurityScopedResource() else {
            throw CocoaError(.fileReadNoPermission)
        }
        defer { folder.stopAccessingSecurityScopedResource() }
        return try work(ChatFolder(url: folder))
    }
}

// iOS only lets an app back into a folder outside its own through a bookmark.
extension Backup {
    init?(bookmark: Data) {
        var isStale = false
        guard let url = try? URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale)
        else {
            return nil
        }
        self.init(folder: url)
    }

    func bookmark() throws -> Data {
        try access { try $0.url.bookmarkData() }
    }
}
