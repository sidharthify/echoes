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
    var attachments: [Attachment]?
    var date = Date.now
    var thinking = ""
    var thinkingTime: TimeInterval?
    var steps: [Step]?
    var model: String?
    var speed: Double?
    // how much of the model's context the chat took up after this reply.
    var tokens: Int?
    var problem: String?

    var isEmpty: Bool {
        text.isEmpty && thinking.isEmpty && problem == nil
    }
}

struct Chat: Codable, Hashable, Identifiable {
    var id = UUID()
    var title: String?
    var messages: [Message] = []
    var branches: [Branch]?
    var isPinned: Bool?

    var name: String {
        let first = messages.first
        return title
            ?? first?.text.split(whereSeparator: \.isNewline).first.map {
                String($0.replacing(/\b[\s,:;]+$/, with: ""))
            }
            ?? first?.attachments?.first?.name
            ?? "New chat"
    }

    // looks at every version, so going back to an older one doesn't move the chat in the list.
    var updated: Date {
        let ends = [messages.last] + (branches ?? []).map(\.messages.last)
        return ends.compactMap { $0?.date }.max() ?? .distantPast
    }

    func contains(_ query: String) -> Bool {
        name.localizedStandardContains(query)
            || messages.contains { $0.text.localizedStandardContains(query) }
    }
}

extension [Chat] {
    // the chats another copy has that are missing here, or that went on longer there.
    func missing(from other: [Chat]) -> [Chat] {
        let known = Dictionary(uniqueKeysWithValues: map { ($0.id, $0.updated) })
        return other.filter { $0.updated > known[$0.id] ?? .distantPast }
    }
}
