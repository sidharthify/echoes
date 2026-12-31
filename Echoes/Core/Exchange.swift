// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// a question and the reply to it. a chat is laid out in these, so the last one can fill the screen.
struct Exchange: Equatable, Identifiable {
    var messages: [Message]

    var id: Message.ID? {
        messages.first?.id
    }
}

extension [Message] {
    var exchanges: [Exchange] {
        reduce(into: []) { exchanges, message in
            if message.role == .user || exchanges.isEmpty {
                exchanges.append(Exchange(messages: [message]))
            } else {
                exchanges[exchanges.count - 1].messages.append(message)
            }
        }
    }
}

extension Chat {
    // for sharing the chat as text.
    var markdown: String {
        let turns = messages.filter { !$0.text.isEmpty }.map { message in
            "**\(message.role == .user ? "You" : message.model ?? "Reply")**\n\n\(message.text)"
        }
        return (["# \(name)"] + turns).joined(separator: "\n\n")
    }
}
