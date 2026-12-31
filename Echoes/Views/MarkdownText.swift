// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct MarkdownText: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(MarkdownBlock.parse(text)) { block in
                BlockView(block: block)
            }
        }
        .textSelection(.enabled)
    }
}

private struct BlockView: View {
    let block: MarkdownBlock

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if block.listDepth > 0 {
                Text(block.listMarker ?? "")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 20, alignment: .trailing)
            }
            content
        }
        .padding(.leading, CGFloat(max(0, block.listDepth - 1)) * 20)
        .padding(.leading, block.isQuote ? 12 : 0)
        .overlay(alignment: .leading) {
            if block.isQuote {
                Capsule()
                    .fill(.fill)
                    .frame(width: 3)
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch block.kind {
        case .paragraph:
            Text(block.text)
        case .heading(let level):
            Text(block.text)
                .font([.title2, .title3, .headline][min(level, 3) - 1])
                .bold()
                .padding(.top, 4)
        case .code(let language):
            CodeBlock(code: String(block.text.characters), language: language)
        case .table(let rows):
            TableBlock(rows: rows)
        case .rule:
            Divider()
        }
    }
}

private struct CodeBlock: View {
    let code: String
    let language: String?

    var body: some View {
        let code = code.trimmingCharacters(in: .newlines)
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language ?? "text")
                    .foregroundStyle(.secondary)
                Spacer()
                CopyButton(text: code)
                    .labelStyle(.iconOnly)
                    .tint(.secondary)
            }
            .font(.footnote)
            .padding([.horizontal, .top], 12)

            ScrollView(.horizontal) {
                Text(colored(code))
                    .font(.system(.footnote, design: .monospaced))
                    .padding(12)
            }
        }
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
    }
}

extension CodeBlock {
    // two colors are enough to find your way around, and both hold up in dark mode.
    private func colored(_ code: String) -> AttributedString {
        let colors: [CodeToken.Kind: Color] = [
            .comment: .secondary, .string: .brown, .number: .brown, .keyword: .accentColor,
        ]
        var text = AttributedString(code)
        for token in CodeToken.find(in: code, language: language) {
            if let range = Range(token.range, in: text) {
                text[range].foregroundColor = colors[token.kind]
            }
        }
        return text
    }
}

private struct TableBlock: View {
    let rows: [[AttributedString]]

    var body: some View {
        ScrollView(.horizontal) {
            Grid(alignment: .topLeading, horizontalSpacing: 16, verticalSpacing: 8) {
                ForEach(rows.indices, id: \.self) { row in
                    GridRow {
                        ForEach(rows[row].indices, id: \.self) { column in
                            Text(rows[row][column])
                                .fontWeight(row == 0 ? .semibold : .regular)
                                .frame(maxWidth: 240, alignment: .leading)
                        }
                    }
                    Divider()
                }
            }
            .font(.subheadline)
        }
    }
}
