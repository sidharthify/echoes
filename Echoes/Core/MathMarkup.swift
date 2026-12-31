// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension String {
    // stands in front of a formula inside a sentence. it's from the range Unicode keeps free for
    // things like this, so no model ever writes it.
    static let formulaMark = "\u{E000}"

    // markdown knows nothing about LaTeX and eats its backslashes. as code it comes through
    // untouched, a formula on its own as a block called math and one in a sentence with a mark.
    var withMathAsCode: String {
        guard contains("$") || contains("\\(") || contains("\\[") else {
            return self
        }
        let code = "(```[\\s\\S]*?(?:```|$)|`[^`\\n]*`)"
        let display = "\\$\\$([\\s\\S]+?)\\$\\$|\\\\\\[([\\s\\S]+?)\\\\\\]"
        // two prices in a sentence aren't a formula, so the dollars have to hug what's in them.
        let inline =
            "\\\\\\((.+?)\\\\\\)|(?<![\\w$\\\\])\\$(?![\\s$])([^$\\n]+?)(?<![\\s\\\\])\\$(?![\\w$])"
        guard let expression = try? NSRegularExpression(pattern: "\(code)|\(display)|\(inline)")
        else {
            return self
        }

        var result = ""
        var end = startIndex
        for match in expression.matches(in: self, range: NSRange(startIndex..., in: self)) {
            guard let whole = Range(match.range, in: self) else {
                continue
            }
            let groups = (1...5).map {
                Range(match.range(at: $0), in: self).map { String(self[$0]) }
            }
            result += self[end..<whole.lowerBound]
            if let formula = groups[1] ?? groups[2] {
                let trimmed = formula.trimmingCharacters(in: .whitespacesAndNewlines)
                result += "\n\n```math\n\(trimmed)\n```\n\n"
            } else if let formula = groups[3] ?? groups[4] {
                result += "`\(Self.formulaMark)\(formula)`"
            } else {
                result += self[whole]
            }
            end = whole.upperBound
        }
        return result + self[end...]
    }
}
