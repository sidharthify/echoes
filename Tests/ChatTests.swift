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

    @Test func previewIsTheLastReplyWithoutMarkdown() {
        var chat = chat
        #expect(chat.preview == "No reply yet")
        chat.messages.append(Message(role: .assistant, text: "## Rivers\n\nThe **Indus**."))
        #expect(chat.preview == "Rivers The Indus.")
        chat.messages.append(Message(role: .assistant, problem: "The connection dropped."))
        #expect(chat.preview == "The connection dropped.")
    }

    @Test func searchCoversNamesAndMessages() {
        #expect(chat.contains("river"))
        #expect(chat.contains("ganga"))
        #expect(!chat.contains("Jhelum"))
    }

    @Test func cuttingDropsTheRest() {
        var chat = chat
        chat.cut(from: chat.messages[2].id)
        #expect(chat.messages.map(\.text) == ["Longest river?\nIn India", "The Ganga."])
    }

    @Test func promptNeverRepeatsASide() {
        let prompt = Prompt(chat: chat, model: "m", instructions: "Be brief.", thinking: false)
        #expect(prompt.messages.map(\.role) == ["system", "user", "assistant", "user"])
        #expect(prompt.messages.last?.content == "And the Indus?\n\nStill there?")
    }

    @Test func promptSkipsEmptyInstructions() {
        let prompt = Prompt(chat: chat, model: "m", instructions: "", thinking: true)
        #expect(prompt.messages.first?.role == "user")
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
