// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing

@testable import EchoesCore

struct BranchTests {
    private var chat = Chat()

    // each message is a second newer than the last, like in a real chat.
    private mutating func say(_ texts: String...) {
        for text in texts {
            let count = chat.messages.count + (chat.branches ?? []).flatMap(\.messages).count
            chat.messages.append(
                Message(
                    role: chat.messages.count.isMultiple(of: 2) ? .user : .assistant,
                    text: text,
                    date: Date(timeIntervalSince1970: Double(count))
                ))
        }
    }

    private var texts: [String] {
        chat.messages.map(\.text)
    }

    @Test mutating func goingBackAndForth() {
        say("q1", "a1", "q2", "a2")
        let old = chat.messages[1].id
        chat.branch(at: old)
        #expect(texts == ["q1"])
        say("a1 again")
        let new = chat.messages[1].id
        #expect(chat.versions(of: new) == [old, new])

        chat.show(version: old)
        #expect(texts == ["q1", "a1", "q2", "a2"])
        #expect(chat.versions(of: old) == [old, new])

        chat.show(version: new)
        #expect(texts == ["q1", "a1 again"])
    }

    @Test mutating func editingTheFirstMessage() {
        say("q1", "a1")
        let old = chat.messages[0].id
        chat.branch(at: old)
        say("q1 edited", "a1 edited")
        #expect(chat.versions(of: chat.messages[0].id).count == 2)
        chat.show(version: old)
        #expect(texts == ["q1", "a1"])
    }

    @Test mutating func versionsInsideVersions() {
        say("q1", "a1", "q2", "a2")
        let first = chat.messages[0].id
        chat.branch(at: chat.messages[3].id)
        say("a2 again")
        chat.branch(at: first)
        say("q1 edited")

        chat.show(version: first)
        #expect(texts == ["q1", "a1", "q2", "a2 again"])
        #expect(chat.versions(of: chat.messages[3].id).count == 2)
    }

    @Test mutating func stoppingEarlyUndoesIt() {
        say("q1", "a1")
        chat.branch(at: chat.messages[1].id)
        chat.undoBranch()
        #expect(texts == ["q1", "a1"])
        chat.undoBranch()
        #expect(texts == ["q1", "a1"])
    }

    @Test mutating func olderVersionsKeepTheirPlaceInTheList() {
        say("q1", "a1")
        let old = chat.messages[1].id
        chat.branch(at: old)
        say("a1 again")
        let updated = chat.updated
        chat.show(version: old)
        #expect(chat.updated == updated)
    }

    // what 0.1.0 saved, before there were branches or attachments.
    @Test func readsOldChats() throws {
        let json = """
            {"id": "\(UUID())", "messages": [
                {"id": "\(UUID())", "role": "user", "text": "Hi", "date": 0, "thinking": ""}
            ]}
            """
        let chat = try JSONDecoder().decode(Chat.self, from: Data(json.utf8))
        #expect(chat.messages.map(\.text) == ["Hi"])
        #expect(chat.versions(of: chat.messages[0].id).count == 1)
    }
}
