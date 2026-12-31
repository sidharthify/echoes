// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

enum BackupError: LocalizedError {
    case insideApp

    var errorDescription: String? {
        "That folder belongs to Echoes, so it's deleted along with the app. Pick another one."
    }
}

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
    private static let key = "backupBookmark"

    static func remembered() -> Backup? {
        var isStale = false
        guard let bookmark = UserDefaults.standard.data(forKey: key),
            let url = try? URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale)
        else {
            return nil
        }
        return Backup(folder: url)
    }

    static func forget() {
        UserDefaults.standard.removeObject(forKey: key)
    }

    func remember() throws {
        UserDefaults.standard.set(try access { try $0.url.bookmarkData() }, forKey: Self.key)
    }
}
