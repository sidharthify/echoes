// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// Foundation parses all of markdown, but Text only draws the inline part of it.
// this keeps one entry per block so the views can lay them out.
struct MarkdownBlock: Equatable, Identifiable {
    enum Kind: Equatable {
        case paragraph
        case heading(level: Int)
        case code(language: String?)
        case table(rows: [[AttributedString]])
        case rule
    }

    let id: Int
    var kind = Kind.paragraph
    var text = AttributedString()
    var listDepth = 0
    var listMarker: String?
    var isQuote = false
}

extension MarkdownBlock {
    static func parse(_ markdown: String) -> [MarkdownBlock] {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .full,
            failurePolicy: .returnPartiallyParsedIfPossible
        )
        guard let parsed = try? AttributedString(markdown: markdown, options: options) else {
            return [MarkdownBlock(id: 0, text: AttributedString(markdown))]
        }

        var blocks: [MarkdownBlock] = []
        var openItem: Int?
        var openTable = Table()
        for (intent, range) in parsed.runs[\.presentationIntent] {
            let parts = intent?.components ?? []
            let text = AttributedString(parsed[range])

            if openTable.add(text, at: parts) {
                if openTable.isNew {
                    blocks.append(MarkdownBlock(id: blocks.count))
                }
                blocks[blocks.count - 1].kind = .table(rows: openTable.rows)
                continue
            }

            var block = MarkdownBlock(id: blocks.count, text: text)
            for part in parts.reversed() {
                block.apply(part.kind)
            }
            let item = parts.first { $0.isListItem }?.identity
            if item == openItem {
                block.listMarker = nil
            }
            openItem = item
            blocks.append(block)
        }
        return blocks
    }

    // called from the outermost part inwards, so a nested list wins over the one around it.
    private mutating func apply(_ kind: PresentationIntent.Kind) {
        switch kind {
        case .header(let level):
            self.kind = .heading(level: level)
        case .codeBlock(let language):
            self.kind = .code(language: language)
        case .thematicBreak:
            self.kind = .rule
        case .blockQuote:
            isQuote = true
        case .unorderedList:
            listDepth += 1
            listMarker = "•"
        case .orderedList:
            listDepth += 1
            listMarker = nil
        case .listItem(let ordinal):
            listMarker = listMarker ?? "\(ordinal)."
        default:
            break
        }
    }
}

// table cells come in one at a time, each knowing its row and table only by identity.
private struct Table {
    private var identity: Int?
    private var row: Int?
    private(set) var rows: [[AttributedString]] = []

    var isNew: Bool {
        rows.count == 1 && rows[0].count == 1
    }

    mutating func add(_ text: AttributedString, at parts: [PresentationIntent.IntentType]) -> Bool {
        guard parts.count >= 3, case .tableCell(let column) = parts[0].kind else {
            return false
        }
        if parts[2].identity != identity {
            self = Table(identity: parts[2].identity)
        }
        if parts[1].identity != row {
            row = parts[1].identity
            rows.append([])
        }
        // empty cells never show up, so the gap they leave is filled here.
        let gap = max(0, column - rows[rows.count - 1].count)
        rows[rows.count - 1] += Array(repeating: AttributedString(), count: gap) + [text]
        return true
    }
}

extension PresentationIntent.IntentType {
    fileprivate var isListItem: Bool {
        if case .listItem = kind {
            return true
        }
        return false
    }
}
