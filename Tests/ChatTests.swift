// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing

@testable import EchoesCore

struct ChatTests {
    private let chat = Chat(messages: [
        Message(role: .user, text: "Longest river?\nIn India"),
        Message(role: .assistant, text: "The Ganga."),
        Message(role: .user, text: "And the Indus?"),
        Message(role: .assistant, problem: "The connection dropped."),
        Message(role: .user, text: "Still there?"),
    ])

    @Test func nameIsTheFirstLineUntilRenamed() {
        var chat = chat
        #expect(chat.name == "Longest river?")
        chat.title = "Rivers"
        #expect(chat.name == "Rivers")
        #expect(Chat().name == "New chat")
    }

    @Test(arguments: [
        ("Fix this,\nplease", "Fix this"), ("Two things: \none", "Two things"), (":)", ":)"),
    ])
    func nameDropsWhatLedToTheNextLine(text: String, name: String) {
        #expect(Chat(messages: [Message(role: .user, text: text)]).name == name)
    }

    @Test func groupsByPeriod() {
        let chats = [0, 1, 3, 7, 20, 400].map { days in
            Chat(messages: [Message(role: .user, date: .now - Double(days) * 86400)])
        }
        let periods = chats.byPeriod()
        #expect(
            periods.map(\.title)
                == ["Today", "Yesterday", "Previous 7 days", "Previous 30 days", "Older"])
        #expect(periods.map(\.chats.count) == [1, 1, 2, 1, 1])
        #expect([Chat]().byPeriod().isEmpty)

        var pinned = chats
        pinned[5].isPinned = true
        #expect(pinned.byPeriod().first == Period(title: "Pinned", chats: [pinned[5]]))
        #expect(pinned.byPeriod().last?.title == "Previous 30 days")
    }

    @Test func searchCoversNamesAndMessages() {
        #expect(chat.contains("river"))
        #expect(chat.contains("ganga"))
        #expect(!chat.contains("Jhelum"))
    }

    @Test func namesWithoutText() {
        let readme = Attachment(name: "README.md", content: .text("# Echoes"))
        let chat = Chat(messages: [Message(role: .user, attachments: [readme])])
        #expect(chat.name == "README.md")
    }

    @Test func restoringTakesMissingAndLongerChats() {
        var longer = chat
        longer.messages.append(Message(role: .assistant, date: .now + 60))
        let other = Chat(messages: [Message(role: .user, text: "Hi")])

        #expect([chat].missing(from: [chat]).isEmpty)
        #expect([longer].missing(from: [chat]).isEmpty)
        #expect([chat].missing(from: [longer, other]) == [longer, other])
    }
}
