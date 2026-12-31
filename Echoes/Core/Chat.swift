// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

struct Message: Codable, Hashable, Identifiable {
    enum Role: String, Codable {
        case user
        case assistant
    }

    var id = UUID()
    var role: Role
    var text = ""
    var date = Date.now
    var thinking = ""
    var thinkingTime: TimeInterval?
    var model: String?
    var speed: Double?
    var problem: String?

    var isEmpty: Bool {
        text.isEmpty && thinking.isEmpty && problem == nil
    }
}

struct Chat: Codable, Hashable, Identifiable {
    var id = UUID()
    var title: String?
    var messages: [Message] = []

    var name: String {
        title ?? messages.first?.text.split(whereSeparator: \.isNewline).first.map(String.init)
            ?? "New chat"
    }

    // the last message without its markdown. only the start of it ever fits in the list.
    var preview: String {
        guard let last = messages.last, last.role == .assistant else {
            return "No reply yet"
        }
        return last.problem
            ?? MarkdownBlock.parse(String(last.text.prefix(300)))
            .map { String($0.text.characters) }
            .joined(separator: " ")
    }

    var updated: Date {
        messages.last?.date ?? .distantPast
    }

    func contains(_ query: String) -> Bool {
        name.localizedStandardContains(query)
            || messages.contains { $0.text.localizedStandardContains(query) }
    }

    // drops a message and everything after it, since later replies were based on it.
    mutating func cut(from id: Message.ID) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else {
            return
        }
        messages.removeSubrange(index...)
    }
}

extension [Chat] {
    // the chats another copy has that are missing here, or that went on longer there.
    func missing(from other: [Chat]) -> [Chat] {
        let known = Dictionary(uniqueKeysWithValues: map { ($0.id, $0.updated) })
        return other.filter { $0.updated > known[$0.id] ?? .distantPast }
    }
}
