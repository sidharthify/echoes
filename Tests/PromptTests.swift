// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing

@testable import EchoesCore

struct PromptTests {
    private let readme = Attachment(name: "README.md", content: .text("# Echoes"))
    private let photo = Attachment(
        name: "sign.jpg", content: .picture(jpeg: Data([1, 2, 3]), text: "Mind the gap"))

    private func prompt(
        _ messages: [Message], seesPictures: Bool = false, searches: Bool = false,
        instructions: String = ""
    ) -> Prompt {
        Prompt(
            chat: Chat(messages: messages), model: "m", seesPictures: seesPictures,
            searches: searches, instructions: instructions, thinking: true)
    }

    @Test func neverRepeatsASide() {
        let messages = [
            Message(role: .user, text: "Hi"),
            Message(role: .assistant, text: "Hello."),
            Message(role: .user, text: "And the Indus?"),
            Message(role: .assistant, problem: "The connection dropped."),
            Message(role: .user, text: "Still there?"),
        ]
        let turns = prompt(messages, instructions: "Be brief.").messages
        #expect(turns.map(\.role) == ["system", "user", "assistant", "user"])
        #expect(turns.last?.text == "And the Indus?\n\nStill there?")
        #expect(prompt(messages).messages.first?.role == "user")
    }

    @Test func searchingAddsToolsAndTheDate() throws {
        let messages = [Message(role: .user, text: "Any news?")]
        #expect(prompt(messages).tools == nil)

        let searching = prompt(messages, searches: true, instructions: "Be brief.")
        #expect(searching.tools?.map(\.function.name) == ["search", "open_page"])
        let system = try #require(searching.messages.first)
        #expect(system.role == "system")
        #expect(system.text.hasPrefix("Be brief.\n\nToday is"))
    }

    @Test func filesComeBeforeTheQuestion() {
        let message = Message(role: .user, text: "Sum it up.", attachments: [readme])
        #expect(
            prompt([message]).messages.first?.text
                == "<file name=\"README.md\">\n# Echoes\n</file>\n\nSum it up.")
    }

    @Test func picturesAreShownOrRead() throws {
        let message = Message(role: .user, text: "What's this?", attachments: [photo])
        let read = try #require(prompt([message]).messages.first)
        #expect(read.pictures.isEmpty)
        #expect(read.text.contains("Mind the gap"))

        let shown = try #require(prompt([message], seesPictures: true).messages.first)
        #expect(shown.pictures == [Data([1, 2, 3])])
        #expect(shown.text == "What's this?")
    }

    @Test func picturesTurnTheContentIntoParts() throws {
        let plain = try encoded(Turn(role: "user", text: "Hi"))
        #expect(plain["content"] as? String == "Hi")

        let parts = try #require(
            try encoded(Turn(role: "user", text: "Hi", pictures: [Data([1, 2, 3])]))["content"]
                as? [[String: Any]])
        #expect(parts.map { $0["type"] as? String } == ["image_url", "text"])
        #expect(
            parts[0]["image_url"] as? [String: String] == ["url": "data:image/jpeg;base64,AQID"])
    }

    private func encoded(_ turn: Turn) throws -> [String: Any] {
        try #require(
            try JSONSerialization.jsonObject(with: JSONEncoder().encode(turn)) as? [String: Any])
    }
}
