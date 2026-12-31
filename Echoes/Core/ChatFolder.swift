// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// chats are plain JSON files, one each. a damaged file only costs that one chat,
// and a backup is the same files in another folder.
struct ChatFolder: Sendable {
    let url: URL

    // files that aren't chats are skipped, since a backup folder can hold anything.
    func read() throws -> [Chat] {
        try FileManager.default
            .contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
            .filter { UUID(uuidString: $0.deletingPathExtension().lastPathComponent) != nil }
            .compactMap { try? JSONDecoder().decode(Chat.self, from: contents(of: $0)) }
    }

    func write(_ chat: Chat) throws {
        try JSONEncoder().encode(chat).write(to: file(for: chat.id), options: .atomic)
    }

    func delete(_ id: Chat.ID) throws {
        do {
            try FileManager.default.removeItem(at: file(for: id))
        } catch CocoaError.fileNoSuchFile {
            return
        }
    }

    func contains(_ other: URL) -> Bool {
        let own = url.resolvingSymlinksInPath().pathComponents
        return other.resolvingSymlinksInPath().pathComponents.starts(with: own)
    }

    private func file(for id: Chat.ID) -> URL {
        url.appending(path: "\(id.uuidString).json")
    }

    // a file in iCloud Drive may not be on the phone yet. a coordinated read downloads it first.
    private func contents(of file: URL) throws -> Data {
        var failure: NSError?
        var result = Result<Data, Error>.failure(CocoaError(.fileReadUnknown))
        NSFileCoordinator().coordinate(readingItemAt: file, error: &failure) { url in
            result = Result { try Data(contentsOf: url) }
        }
        if let failure {
            throw failure
        }
        return try result.get()
    }
}
