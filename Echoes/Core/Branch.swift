// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// the rest of a chat as it was before a message in it was edited or tried again.
// nothing is thrown away, so every version can come back.
struct Branch: Codable, Hashable {
    // the message it followed, or nil if it was the start of the chat.
    let parent: Message.ID?
    let messages: [Message]
}

extension Chat {
    // puts a message and everything after it aside to make room for another version.
    mutating func branch(at id: Message.ID) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else {
            return
        }
        let branch = Branch(parent: parent(at: index), messages: Array(messages[index...]))
        branches = (branches ?? []) + [branch]
        messages.removeSubrange(index...)
    }

    // the first messages of every version that starts where this one does, oldest first.
    func versions(of id: Message.ID) -> [Message.ID] {
        guard let index = messages.firstIndex(where: { $0.id == id }) else {
            return []
        }
        let parent = parent(at: index)
        let others = (branches ?? []).filter { $0.parent == parent }.compactMap(\.messages.first)
        return ([messages[index]] + others).sorted { $0.date < $1.date }.map(\.id)
    }

    mutating func show(version id: Message.ID) {
        guard let index = branches?.firstIndex(where: { $0.messages.first?.id == id }),
            let branch = branches?.remove(at: index)
        else {
            return
        }
        let start = messages.indices.first { parent(at: $0) == branch.parent }
        if let start {
            self.branch(at: messages[start].id)
        }
        messages += branch.messages
    }

    // brings back what was there if trying again was stopped before anything came of it.
    mutating func undoBranch() {
        if let last = branches?.last, last.parent == messages.last?.id,
            let first = last.messages.first
        {
            show(version: first.id)
        }
    }

    private func parent(at index: Int) -> Message.ID? {
        index > 0 ? messages[index - 1].id : nil
    }
}
