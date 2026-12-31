// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// a rough idea of what's what in a piece of code, close enough for any language a model writes in.
struct CodeToken: Equatable {
    enum Kind: CaseIterable {
        case comment
        case string
        case number
        case keyword
    }

    let kind: Kind
    let range: Range<String.Index>
}

extension CodeToken {
    private static let hashComments: Set = [
        "bash", "cmake", "dockerfile", "fish", "ini", "make", "makefile", "nix", "perl", "py",
        "python", "rb", "ruby", "sh", "shell", "toml", "yaml", "yml", "zsh",
    ]
    // everywhere else two dashes take one away from a number.
    private static let dashComments: Set = ["ada", "elm", "haskell", "hs", "lua", "sql", "vhdl"]

    private static let keywords = """
        and as async await break case catch class const continue def default defer do elif else \
        end enum except extension export extern false final finally fn for from func function guard \
        if impl import in inherit interface is lambda let loop match mod mut new nil none None not \
        null or package pass private protocol pub public raise rec return self static struct super \
        switch template then this throw throws trait true True False try type typedef typename \
        union unsafe use using var virtual void where while with yield
        """

    static func find(in code: String, language: String?) -> [CodeToken] {
        let language = language?.lowercased() ?? ""
        let comment =
            if hashComments.contains(language) {
                "#[^\\n]*"
            } else if dashComments.contains(language) {
                "--[^\\n]*"
            } else {
                "//[^\\n]*|/\\*[\\s\\S]*?(?:\\*/|$)"
            }
        let words = keywords.split(separator: " ").joined(separator: "|")
        // whichever starts first wins, so a keyword inside a comment stays part of the comment.
        let pattern =
            "(\(comment))|(\"(?:\\\\.|[^\"\\\\\\n])*\"|'(?:\\\\.|[^'\\\\\\n])*')"
            + "|(\\b\\d[\\w.]*\\b)|(\\b(?:\(words))\\b)"
        guard let expression = try? NSRegularExpression(pattern: pattern) else {
            return []
        }

        let whole = NSRange(code.startIndex..., in: code)
        return expression.matches(in: code, range: whole).compactMap { match in
            for (group, kind) in zip(1..., Kind.allCases) {
                if let range = Range(match.range(at: group), in: code) {
                    return CodeToken(kind: kind, range: range)
                }
            }
            return nil
        }
    }
}
