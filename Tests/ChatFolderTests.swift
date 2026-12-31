// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing

@testable import EchoesCore

struct ChatFolderTests {
    private let folder: ChatFolder

    init() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        folder = ChatFolder(url: url)
    }

    @Test func readsBackWhatItWrote() throws {
        let chat = Chat(title: "Rivers", messages: [Message(role: .user, text: "Longest?")])
        try folder.write(chat)
        #expect(try folder.read() == [chat])

        try folder.delete(chat.id)
        try folder.delete(chat.id)
        #expect(try folder.read().isEmpty)
    }

    @Test func knowsItsOwnFolders() {
        #expect(folder.contains(folder.url))
        #expect(folder.contains(folder.url.appending(path: "inside")))
        #expect(!folder.contains(folder.url.deletingLastPathComponent()))
        #expect(!folder.contains(folder.url.deletingLastPathComponent().appending(path: "other")))
    }

    @Test func skipsWhatIsNotAChat() throws {
        let chat = Chat()
        try folder.write(chat)
        for name in ["notes.json", "\(UUID().uuidString).json"] {
            try Data("nope".utf8).write(to: folder.url.appending(path: name))
        }
        #expect(try folder.read() == [chat])
    }
}
