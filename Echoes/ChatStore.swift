// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Observation

@MainActor
@Observable
final class ChatStore {
    private(set) var chats: [Chat] = []
    private(set) var backup: Backup?
    private(set) var backupProblem: String?
    var problem: String?

    private let folder = ChatFolder(url: .documentsDirectory)
    private static let bookmarkKey = "backupBookmark"

    init() {
        attempt { chats = try folder.read().sorted { $0.updated > $1.updated } }
        backup = UserDefaults.standard.data(forKey: Self.bookmarkKey).flatMap(Backup.init)
    }

    subscript(id: Chat.ID) -> Chat? {
        chats.first { $0.id == id }
    }

    func save(_ chat: Chat) {
        attempt { try folder.write(chat) }
        chats.removeAll { $0.id == chat.id }
        let index = chats.firstIndex { $0.updated < chat.updated } ?? chats.endIndex
        chats.insert(chat, at: index)
        mirror { try await $0.write([chat]) }
    }

    func delete(_ id: Chat.ID) {
        attempt { try folder.delete(id) }
        chats.removeAll { $0.id == id }
        mirror { try await $0.delete(id) }
    }

    // picking a folder that already has a backup in it is also how chats are restored.
    // returns how many came back.
    func backUp(to url: URL) async throws -> Int {
        let backup = Backup(folder: url)
        let restored = chats.missing(from: try await backup.read())
        UserDefaults.standard.set(try await backup.bookmark(), forKey: Self.bookmarkKey)
        restored.forEach(save)
        try await backup.write(chats)
        self.backup = backup
        backupProblem = nil
        return restored.count
    }

    func stopBackingUp() {
        UserDefaults.standard.removeObject(forKey: Self.bookmarkKey)
        backup = nil
        backupProblem = nil
    }

    private func attempt(_ work: () throws -> Void) {
        do {
            try work()
        } catch {
            problem = error.localizedDescription
        }
    }

    private func mirror(_ work: @escaping (Backup) async throws -> Void) {
        guard let backup else {
            return
        }
        Task {
            do {
                try await work(backup)
                backupProblem = nil
            } catch {
                backupProblem = error.localizedDescription
            }
        }
    }
}
