// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

struct Attachment: Codable, Hashable, Identifiable {
    // models only take text and pictures, so every file ends up as one of these.
    // the text in a picture is kept for models that can't see.
    enum Content: Codable, Hashable {
        case text(String)
        case picture(jpeg: Data, text: String)
    }

    var id = UUID()
    let name: String
    let content: Content

    var picture: Data? {
        if case .picture(let jpeg, _) = content {
            return jpeg
        }
        return nil
    }

    // how the file reads in a prompt.
    var text: String {
        switch content {
        case .text(let text):
            "<file name=\"\(name)\">\n\(text)\n</file>"
        case .picture(_, let text):
            "<picture name=\"\(name)\">\nYou can't see this picture, but it says:\n\(text)\n</picture>"
        }
    }
}

// what's in the message field.
struct Draft: Equatable {
    var text = ""
    var attachments: [Attachment] = []

    var isEmpty: Bool {
        attachments.isEmpty && text.allSatisfy(\.isWhitespace)
    }
}
