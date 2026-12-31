// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing

@testable import EchoesCore

struct ExchangeTests {
    private let chat = Chat(
        title: "Rivers",
        messages: [
            Message(role: .user, text: "q1"),
            Message(role: .assistant, text: "a1", model: "small"),
            Message(role: .user, text: "q2"),
        ])

    @Test func everyQuestionStartsOne() {
        #expect(chat.messages.exchanges.map { $0.messages.map(\.text) } == [["q1", "a1"], ["q2"]])
        #expect(chat.messages.exchanges.map(\.id) == [chat.messages[0].id, chat.messages[2].id])
        #expect([Message]().exchanges.isEmpty)
    }

    @Test func sharing() {
        #expect(chat.markdown == "# Rivers\n\n**You**\n\nq1\n\n**small**\n\na1\n\n**You**\n\nq2")
    }
}

struct CodeTokenTests {
    private func tokens(_ code: String, _ language: String?) -> [String] {
        CodeToken.find(in: code, language: language).map { "\($0.kind) \(code[$0.range])" }
    }

    @Test func cCode() {
        #expect(
            tokens("return \"a // b\"; // if 0x1F", "c")
                == ["keyword return", "string \"a // b\"", "comment // if 0x1F"])
        #expect(tokens("#include <a.h>\nint x = 42;", "c") == ["number 42"])
        #expect(tokens("/* still open", "c") == ["comment /* still open"])
        #expect(tokens("j--; i", "c").isEmpty)
        #expect(tokens("j -- why", "lua") == ["comment -- why"])
    }

    @Test func hashLanguages() {
        #expect(
            tokens("if x: # why\n    pass", "Python")
                == ["keyword if", "comment # why", "keyword pass"])
        #expect(tokens("format = 1", nil) == ["number 1"])
    }
}
