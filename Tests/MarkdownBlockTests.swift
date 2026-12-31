// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing

@testable import EchoesCore

struct MarkdownBlockTests {
    private func plain(_ text: AttributedString) -> String {
        String(text.characters)
    }

    @Test func headingsAndParagraphs() {
        let blocks = MarkdownBlock.parse("## Title\n\nSome **bold** text.\n\n---\n\n> Quoted")
        #expect(blocks.map(\.kind) == [.heading(level: 2), .paragraph, .rule, .paragraph])
        #expect(plain(blocks[1].text) == "Some bold text.")
        #expect(blocks.map(\.isQuote) == [false, false, false, true])
    }

    @Test func nestedLists() {
        let blocks = MarkdownBlock.parse(
            """
            3. three

               still three
            4. four
               - inner
            """)
        #expect(blocks.map(\.listMarker) == ["3.", nil, "4.", "•"])
        #expect(blocks.map(\.listDepth) == [1, 1, 1, 2])
    }

    @Test func unfinishedCodeIsAlreadyCode() {
        let blocks = MarkdownBlock.parse("Here:\n\n```c\nint main(void)\n{")
        #expect(blocks.last?.kind == .code(language: "c"))
        #expect(blocks.last.map { plain($0.text) }?.hasPrefix("int main(void)\n{") == true)
    }

    @Test func tablesKeepEmptyCellsInPlace() throws {
        let blocks = MarkdownBlock.parse(
            """
            | a | b | c |
            |---|---|---|
            | 1 |   | 3 |

            After
            """)
        guard case .table(let rows) = try #require(blocks.first).kind else {
            Issue.record("expected a table")
            return
        }
        #expect(rows.map { $0.map(plain) } == [["a", "b", "c"], ["1", "", "3"]])
        #expect(blocks.count == 2)
    }
}
