// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

struct Prompt: Encodable {
    let model: String
    let messages: [Turn]
    let chatTemplateKwargs: [String: Bool]
    let stream = true
    let returnProgress = true

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case chatTemplateKwargs = "chat_template_kwargs"
        case stream
        case returnProgress = "return_progress"
    }

    init(chat: Chat, model: String, seesPictures: Bool, instructions: String, thinking: Bool) {
        self.model = model
        chatTemplateKwargs = ["enable_thinking": thinking]

        let system = instructions.isEmpty ? [] : [Turn(role: "system", text: instructions)]
        messages = chat.messages.reduce(into: system) { turns, message in
            let turn = Turn(message, seesPictures: seesPictures)
            if turn.text.isEmpty, turn.pictures.isEmpty {
                return
            }
            // a reply that failed leaves two questions in a row, and some models refuse those.
            if let last = turns.indices.last, turns[last].role == turn.role {
                turns[last].text += "\n\n" + turn.text
                turns[last].pictures += turn.pictures
            } else {
                turns.append(turn)
            }
        }
    }
}

struct Turn: Equatable {
    let role: String
    var text: String
    var pictures: [Data] = []
}

extension Turn {
    init(_ message: Message, seesPictures: Bool) {
        let attachments = message.attachments ?? []
        let shown = seesPictures ? attachments.compactMap(\.picture) : []
        let read = attachments.filter { !seesPictures || $0.picture == nil }.map(\.text)
        self.init(
            role: message.role.rawValue,
            text: (read + [message.text]).filter { !$0.isEmpty }.joined(separator: "\n\n"),
            pictures: shown
        )
    }
}

extension Turn: Encodable {
    private struct Part: Encodable {
        let type: String
        var text: String?
        var url: [String: String]?

        enum CodingKeys: String, CodingKey {
            case type
            case text
            case url = "image_url"
        }
    }

    private enum CodingKeys: String, CodingKey {
        case role
        case content
    }

    // plain text for as long as possible, since not every chat template takes a list of parts.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(role, forKey: .role)
        guard !pictures.isEmpty else {
            try container.encode(text, forKey: .content)
            return
        }
        let shown = pictures.map { jpeg in
            Part(
                type: "image_url",
                url: ["url": "data:image/jpeg;base64,\(jpeg.base64EncodedString())"])
        }
        let written = text.isEmpty ? [] : [Part(type: "text", text: text)]
        try container.encode(shown + written, forKey: .content)
    }
}
