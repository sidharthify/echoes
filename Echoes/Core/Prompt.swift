// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

struct Prompt: Encodable {
    struct Turn: Encodable, Equatable {
        let role: String
        var content: String
    }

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

    init(chat: Chat, model: String, instructions: String, thinking: Bool) {
        self.model = model
        chatTemplateKwargs = ["enable_thinking": thinking]

        let system = instructions.isEmpty ? [] : [Turn(role: "system", content: instructions)]
        messages = chat.messages.filter { !$0.text.isEmpty }.reduce(into: system) {
            turns, message in
            // a reply that failed leaves two questions in a row, and some models refuse those.
            if let last = turns.indices.last, turns[last].role == message.role.rawValue {
                turns[last].content += "\n\n" + message.text
            } else {
                turns.append(Turn(role: message.role.rawValue, content: message.text))
            }
        }
    }
}
